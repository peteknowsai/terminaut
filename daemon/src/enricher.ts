import { readdir, readFile, stat } from "fs/promises";
import { join, basename } from "path";
import type {
  SessionState,
  PullRequest,
  Skill,
  BackgroundTask,
  GSDState,
  FeatureInfo,
  StepInfo,
  CurrentFeature,
  DebugSession,
  QuickTask,
  GSDMode,
  TodoItem
} from "./types";

const HOME = process.env.HOME || "";
const TERMINAUT_DIR = join(HOME, ".terminaut");
const CLAUDE_DIR = join(HOME, ".claude");

/**
 * Enrich a basic session state with git info, GitHub PRs, and skills.
 * This is the heavy lifting that was previously done in terminaut-sync.sh.
 */
export async function enrichState(state: SessionState): Promise<SessionState> {
  const cwd = expandPath(state.cwd || "~");
  console.log(`[Enricher] Enriching state for cwd: ${state.cwd} -> ${cwd}`);

  // Parse transcript for accurate context usage and metrics (if available)
  const [transcriptContext, transcriptMetrics] = state.transcriptPath
    ? await Promise.all([
        parseTranscriptContext(state.transcriptPath),
        parseTranscriptToolCalls(state.transcriptPath),
      ])
    : [null, null];

  const [gitInfo, prs, skills, backgroundTasks, gsd] = await Promise.all([
    getGitInfo(cwd),
    getGitHubPRs(cwd),
    scanSkills(cwd),
    getBackgroundTasks(state),
    getGSDState(cwd),
  ]);

  console.log(`[Enricher] Git info:`, gitInfo);
  if (gsd) {
    console.log(`[Enricher] GSD state:`, gsd);
  }

  // Build enriched state, overriding context values if transcript parsing succeeded
  const enriched: SessionState = {
    ...state,
    ...gitInfo,
    openPRs: prs,
    skills,
    backgroundTasks,
    gsd,
  };

  if (transcriptContext) {
    enriched.contextPercent = transcriptContext.contextPercent;
    enriched.contextTokens = transcriptContext.contextTokens;
    enriched.contextMaxTokens = transcriptContext.contextMaxTokens;
  }

  if (transcriptMetrics) {
    enriched.toolCallCount = transcriptMetrics.toolCallCount;
  }

  return enriched;
}

function expandPath(path: string): string {
  if (path.startsWith("~")) {
    return join(HOME, path.slice(1));
  }
  return path;
}

interface TranscriptContext {
  contextPercent: number;
  contextTokens: number;
  contextMaxTokens: number;
}

/**
 * Parse the transcript JSONL file to get accurate context usage.
 * Reads from the end of the file to find the most recent usage data.
 */
async function parseTranscriptContext(transcriptPath: string): Promise<TranscriptContext | null> {
  try {
    const content = await readFile(transcriptPath, "utf-8");
    const lines = content.trim().split("\n");

    // Read from the end to find the most recent usage data
    const maxLines = Math.min(50, lines.length);
    for (let i = lines.length - 1; i >= lines.length - maxLines && i >= 0; i--) {
      try {
        const entry = JSON.parse(lines[i]);

        // Skip sidechain entries and API errors
        if (entry.isSidechain || entry.isApiErrorMessage) continue;

        // Look for usage data in message
        const usage = entry.message?.usage;
        if (!usage) continue;

        // Calculate total tokens in current context
        const tokens = (usage.input_tokens || 0)
                     + (usage.cache_read_input_tokens || 0)
                     + (usage.cache_creation_input_tokens || 0);

        if (tokens > 0) {
          const maxTokens = 200000; // Claude's context window
          const percent = Math.round((tokens / maxTokens) * 100);

          console.log(`[Enricher] Transcript context: ${tokens} tokens = ${percent}%`);
          return {
            contextPercent: percent,
            contextTokens: tokens,
            contextMaxTokens: maxTokens,
          };
        }
      } catch {
        // Skip malformed lines
        continue;
      }
    }

    console.log(`[Enricher] No usage data found in transcript`);
    return null;
  } catch (error) {
    console.log(`[Enricher] Failed to parse transcript: ${error}`);
    return null;
  }
}

interface TranscriptMetrics {
  toolCallCount: number;
}

/**
 * Parse the transcript JSONL file to count tool calls.
 * Tool calls are in assistant messages under message.content[].type == "tool_use"
 */
async function parseTranscriptToolCalls(transcriptPath: string): Promise<TranscriptMetrics | null> {
  try {
    const content = await readFile(transcriptPath, "utf-8");
    const lines = content.trim().split("\n");

    let toolCallCount = 0;

    for (const line of lines) {
      try {
        const entry = JSON.parse(line);

        // Only process assistant messages
        if (entry.type !== "assistant") continue;

        // Skip sidechain entries
        if (entry.isSidechain) continue;

        // Count tool_use blocks in message.content array
        const contentArray = entry.message?.content;
        if (!Array.isArray(contentArray)) continue;

        for (const block of contentArray) {
          if (block.type === "tool_use") {
            toolCallCount++;
          }
        }
      } catch {
        // Skip malformed lines
        continue;
      }
    }

    console.log(`[Enricher] Transcript tool calls: ${toolCallCount}`);
    return { toolCallCount };
  } catch (error) {
    console.log(`[Enricher] Failed to parse transcript for tool calls: ${error}`);
    return null;
  }
}

interface GitInfo {
  gitBranch?: string;
  gitUncommitted?: number;
  gitAhead?: number;
  gitBehind?: number;
  gitLastCommit?: string;
  commitsThisWeek?: number;
}

async function runGit(cwd: string, args: string[]): Promise<{ exitCode: number; stdout: string }> {
  try {
    const proc = Bun.spawn(["git", "-C", cwd, ...args], {
      stdout: "pipe",
      stderr: "pipe",
    });
    const stdout = await new Response(proc.stdout).text();
    const exitCode = await proc.exited;
    return { exitCode, stdout };
  } catch {
    return { exitCode: 1, stdout: "" };
  }
}

async function getGitInfo(cwd: string): Promise<GitInfo> {
  try {
    // Check if it's a git repo
    const gitCheck = await runGit(cwd, ["rev-parse", "--git-dir"]);
    if (gitCheck.exitCode !== 0) {
      return {};
    }

    // Get branch name
    const branchResult = await runGit(cwd, ["branch", "--show-current"]);
    const gitBranch = branchResult.stdout.trim() || undefined;

    // Get uncommitted count
    const statusResult = await runGit(cwd, ["status", "--porcelain"]);
    const gitUncommitted = statusResult.stdout.split("\n").filter(Boolean).length;

    // Get ahead/behind remote tracking branch
    let gitAhead = 0;
    let gitBehind = 0;

    const trackingResult = await runGit(cwd, ["rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}"]);
    const trackingBranch = trackingResult.stdout.trim();

    if (trackingBranch && trackingResult.exitCode === 0) {
      const behindResult = await runGit(cwd, ["rev-list", `HEAD..${trackingBranch}`, "--count"]);
      gitBehind = parseInt(behindResult.stdout.trim()) || 0;

      const aheadResult = await runGit(cwd, ["rev-list", `${trackingBranch}..HEAD`, "--count"]);
      gitAhead = parseInt(aheadResult.stdout.trim()) || 0;
    }

    // Get time since last commit
    let gitLastCommit: string | undefined;
    const lastCommitResult = await runGit(cwd, ["log", "-1", "--format=%ct"]);
    const lastCommitEpoch = parseInt(lastCommitResult.stdout.trim());

    if (lastCommitEpoch) {
      const secondsAgo = Math.floor(Date.now() / 1000) - lastCommitEpoch;
      if (secondsAgo < 60) {
        gitLastCommit = "just now";
      } else if (secondsAgo < 3600) {
        gitLastCommit = `${Math.floor(secondsAgo / 60)}m ago`;
      } else if (secondsAgo < 86400) {
        gitLastCommit = `${Math.floor(secondsAgo / 3600)}h ago`;
      } else {
        gitLastCommit = `${Math.floor(secondsAgo / 86400)}d ago`;
      }
    }

    // Get commits this week (7 days)
    let commitsThisWeek = 0;
    const weekAgoResult = await runGit(cwd, ["rev-list", "--count", "--since=7.days", "HEAD"]);
    if (weekAgoResult.exitCode === 0) {
      commitsThisWeek = parseInt(weekAgoResult.stdout.trim()) || 0;
    }

    return {
      gitBranch,
      gitUncommitted,
      gitAhead,
      gitBehind,
      gitLastCommit,
      commitsThisWeek,
    };
  } catch (error) {
    console.error("[Enricher] Git info error:", error);
    return {};
  }
}

async function runCommand(cmd: string, args: string[]): Promise<{ exitCode: number; stdout: string }> {
  try {
    const proc = Bun.spawn([cmd, ...args], {
      stdout: "pipe",
      stderr: "pipe",
    });
    const stdout = await new Response(proc.stdout).text();
    const exitCode = await proc.exited;
    return { exitCode, stdout };
  } catch {
    return { exitCode: 1, stdout: "" };
  }
}

async function getGitHubPRs(cwd: string): Promise<PullRequest[]> {
  try {
    // Get origin remote URL
    const originResult = await runGit(cwd, ["remote", "get-url", "origin"]);
    const originUrl = originResult.stdout.trim();
    if (!originUrl || originResult.exitCode !== 0) return [];

    // Extract owner/repo from URL
    const match = originUrl.match(/github\.com[:/]([^/]+)\/([^/.]+)/);
    if (!match) return [];

    const [, owner, repo] = match;

    // Only fetch PRs for peteknowsai repos
    if (owner !== "peteknowsai") return [];

    const repoPath = `${owner}/${repo}`;

    // Fetch open PRs
    const prResult = await runCommand("gh", [
      "pr", "list", "--repo", repoPath, "--state", "open", "--limit", "10",
      "--json", "number,title,author,isDraft,updatedAt"
    ]);
    if (prResult.exitCode !== 0) return [];

    const prs: PullRequest[] = JSON.parse(prResult.stdout).map((pr: Record<string, unknown>) => ({
      number: pr.number as number,
      title: pr.title as string,
      author: (pr.author as Record<string, string>)?.login,
      isDraft: pr.isDraft as boolean,
      updatedAt: pr.updatedAt as string,
      state: "open" as const,
    }));

    // Fetch recently closed PRs (within last hour)
    const oneHourAgo = new Date(Date.now() - 60 * 60 * 1000).toISOString();
    const closedResult = await runCommand("gh", [
      "pr", "list", "--repo", repoPath, "--state", "closed", "--limit", "10",
      "--json", "number,title,author,isDraft,updatedAt,closedAt,state"
    ]);

    if (closedResult.exitCode === 0) {
      const closedPrs = JSON.parse(closedResult.stdout)
        .filter((pr: Record<string, unknown>) => (pr.closedAt as string) >= oneHourAgo)
        .map((pr: Record<string, unknown>) => ({
          number: pr.number as number,
          title: pr.title as string,
          author: (pr.author as Record<string, string>)?.login,
          isDraft: pr.isDraft as boolean,
          updatedAt: pr.updatedAt as string,
          state: pr.state as "closed" | "merged",
          closedAt: pr.closedAt as string,
        }));

      return [...prs, ...closedPrs].sort((a, b) => b.number - a.number);
    }

    return prs;
  } catch (error) {
    console.error("[Enricher] GitHub PRs error:", error);
    return [];
  }
}

// Built-in agents that come with Claude Code
const BUILTIN_AGENTS: Skill[] = [
  { name: "Bash", type: "agent", scope: "system", origin: "builtin", description: "Command execution specialist" },
  { name: "Explore", type: "agent", scope: "system", origin: "builtin", description: "Fast codebase exploration" },
  { name: "Plan", type: "agent", scope: "system", origin: "builtin", description: "Implementation planning" },
  { name: "test-coverage-analyzer", type: "agent", scope: "system", origin: "builtin", description: "Analyze test coverage" },
  { name: "performance-optimizer", type: "agent", scope: "system", origin: "builtin", description: "Performance optimization" },
  { name: "security-vulnerability-scanner", type: "agent", scope: "system", origin: "builtin", description: "Security scanning" },
  { name: "smart-doc-generator", type: "agent", scope: "system", origin: "builtin", description: "Documentation generation" },
];

// Built-in tools that come with Claude Code
const BUILTIN_TOOLS: Skill[] = [
  { name: "Read", type: "tool", scope: "system", origin: "builtin", description: "Read files" },
  { name: "Write", type: "tool", scope: "system", origin: "builtin", description: "Write files" },
  { name: "Edit", type: "tool", scope: "system", origin: "builtin", description: "Edit files" },
  { name: "Glob", type: "tool", scope: "system", origin: "builtin", description: "Find files by pattern" },
  { name: "Grep", type: "tool", scope: "system", origin: "builtin", description: "Search file contents" },
  { name: "Bash", type: "tool", scope: "system", origin: "builtin", description: "Run shell commands" },
  { name: "WebFetch", type: "tool", scope: "system", origin: "builtin", description: "Fetch web content" },
  { name: "WebSearch", type: "tool", scope: "system", origin: "builtin", description: "Search the web" },
  { name: "TodoWrite", type: "tool", scope: "system", origin: "builtin", description: "Manage task list" },
  { name: "Task", type: "tool", scope: "system", origin: "builtin", description: "Launch sub-agents" },
  { name: "NotebookEdit", type: "tool", scope: "system", origin: "builtin", description: "Edit Jupyter notebooks" },
];

async function scanSkills(cwd: string): Promise<Skill[]> {
  const skills: Skill[] = [];

  // Add built-in agents and tools
  skills.push(...BUILTIN_AGENTS);
  skills.push(...BUILTIN_TOOLS);

  // Scan system skills (~/.claude/)
  skills.push(...(await scanSkillDirectory(CLAUDE_DIR, "system")));

  // Scan project skills (project/.claude/)
  const projectClaudeDir = join(cwd, ".claude");
  skills.push(...(await scanSkillDirectory(projectClaudeDir, "project")));

  return skills;
}

async function scanSkillDirectory(baseDir: string, scope: "system" | "project"): Promise<Skill[]> {
  const skills: Skill[] = [];

  try {
    // Scan commands/*.md
    const commandsDir = join(baseDir, "commands");
    try {
      const commandFiles = await readdir(commandsDir);
      for (const file of commandFiles) {
        if (!file.endsWith(".md")) continue;
        const name = file.replace(".md", "");
        const description = await extractDescription(join(commandsDir, file));
        skills.push({ name, type: "command", scope, origin: "custom", description });
      }
    } catch {
      // Directory doesn't exist
    }

    // Scan skills/*/SKILL.md
    const skillsDir = join(baseDir, "skills");
    try {
      const skillDirs = await readdir(skillsDir);
      for (const dir of skillDirs) {
        const skillFile = join(skillsDir, dir, "SKILL.md");
        try {
          await stat(skillFile);
          const description = await extractDescription(skillFile);
          skills.push({ name: dir, type: "skill", scope, origin: "custom", description });
        } catch {
          // SKILL.md doesn't exist
        }
      }
    } catch {
      // Directory doesn't exist
    }

    // Scan agents/*.md
    const agentsDir = join(baseDir, "agents");
    try {
      const agentFiles = await readdir(agentsDir);
      for (const file of agentFiles) {
        if (!file.endsWith(".md")) continue;
        const name = file.replace(".md", "");
        const description = await extractDescription(join(agentsDir, file));
        skills.push({ name, type: "agent", scope, origin: "custom", description });
      }
    } catch {
      // Directory doesn't exist
    }

    // Scan tools/*.md
    const toolsDir = join(baseDir, "tools");
    try {
      const toolFiles = await readdir(toolsDir);
      for (const file of toolFiles) {
        if (!file.endsWith(".md")) continue;
        const name = file.replace(".md", "");
        const description = await extractDescription(join(toolsDir, file));
        skills.push({ name, type: "tool", scope, origin: "custom", description });
      }
    } catch {
      // Directory doesn't exist
    }
  } catch {
    // Base directory doesn't exist
  }

  return skills;
}

async function extractDescription(filePath: string): Promise<string | undefined> {
  try {
    const content = await readFile(filePath, "utf-8");
    // Extract from YAML frontmatter
    const frontmatterMatch = content.match(/^---\n([\s\S]*?)\n---/);
    if (frontmatterMatch) {
      const descMatch = frontmatterMatch[1].match(/^description:\s*(.+)$/m);
      if (descMatch) {
        return descMatch[1].trim();
      }
    }
    return undefined;
  } catch {
    return undefined;
  }
}

/**
 * Convert feature name to directory slug (lowercase, hyphens)
 */
function toFeatureSlug(name: string): string {
  return name.toLowerCase().replace(/\s+/g, "-").replace(/[^a-z0-9-]/g, "");
}

async function getBackgroundTasks(state: SessionState): Promise<BackgroundTask[]> {
  // Background tasks are already parsed from transcript by terminaut-sync.sh
  // We just pass them through (or we could re-parse the transcript here)
  return state.backgroundTasks || [];
}

/**
 * Parse ROADMAP.md for features list
 * Matches lines with status markers: ✓ (complete), ◆ (in_progress), ○ (pending)
 * Format: - ✓ Feature Name (size)
 * Or with markdown emphasis: - ✓ **Feature Name** (medium)
 */
async function parseRoadmapFeatures(cwd: string): Promise<FeatureInfo[]> {
  const roadmapFile = join(cwd, ".planning", "ROADMAP.md");

  try {
    const content = await readFile(roadmapFile, "utf-8");
    const features: FeatureInfo[] = [];

    // Match lines like:
    // - ✓ Feature Name (small)
    // - ◆ **Current Feature** (medium)
    // - ○ Future Feature (large)
    // Also handle [x] and [ ] checkbox format for backwards compat
    const featureRegex = /^[-*]\s*(?:(✓|◆|○)|\[([ x])\])\s*\*{0,2}([^*\n(]+)\*{0,2}(?:\s*\((\w+)\))?/gm;

    let match;
    while ((match = featureRegex.exec(content)) !== null) {
      const marker = match[1] || (match[2] === 'x' ? '✓' : match[2] === ' ' ? '○' : null);
      const name = match[3].trim();
      const sizeStr = match[4]?.toLowerCase();

      if (!marker) continue;

      let status: "complete" | "in_progress" | "pending";
      if (marker === '✓') {
        status = "complete";
      } else if (marker === '◆') {
        status = "in_progress";
      } else {
        status = "pending";
      }

      let size: "small" | "medium" | "large" | undefined;
      if (sizeStr === "small" || sizeStr === "s") size = "small";
      else if (sizeStr === "medium" || sizeStr === "m") size = "medium";
      else if (sizeStr === "large" || sizeStr === "l") size = "large";

      features.push({ name, status, size });
    }

    console.log(`[Enricher] Parsed ${features.length} features from ROADMAP.md`);
    return features;
  } catch (error) {
    console.log(`[Enricher] Failed to parse ROADMAP.md: ${error}`);
    return [];
  }
}

/**
 * Parse PLAN.md for steps with [x]/[ ] checkboxes
 */
async function parseSteps(planPath: string): Promise<StepInfo[]> {
  try {
    const content = await readFile(planPath, "utf-8");
    const steps: StepInfo[] = [];

    // Match lines like:
    // - [x] Step completed
    // - [ ] Step pending
    // Also match with leading whitespace for nested items
    const stepRegex = /^\s*[-*]\s*\[([ x])\]\s*(.+)$/gm;

    let match;
    while ((match = stepRegex.exec(content)) !== null) {
      const complete = match[1] === 'x';
      const name = match[2].trim();
      steps.push({ name, complete });
    }

    return steps;
  } catch {
    return [];
  }
}

/**
 * Parse STATE.md for current feature, debug session, or quick task
 */
async function parseStateFile(cwd: string): Promise<{
  currentFeatureName?: string;
  currentFeatureSize?: "small" | "medium" | "large";
  currentDebug?: DebugSession;
  currentQuick?: QuickTask;
  mode: GSDMode;
}> {
  const stateFile = join(cwd, ".planning", "STATE.md");

  try {
    const content = await readFile(stateFile, "utf-8");

    // Detect mode from content
    let mode: GSDMode = "idle";
    let currentFeatureName: string | undefined;
    let currentFeatureSize: "small" | "medium" | "large" | undefined;
    let currentDebug: DebugSession | undefined;
    let currentQuick: QuickTask | undefined;

    // Look for "Feature: Feature Name" or "Current Feature: ..."
    const featureMatch = content.match(/(?:Current\s+)?Feature:\s*\*{0,2}([^*\n]+)\*{0,2}(?:\s*\((\w+)\))?/i);
    if (featureMatch) {
      currentFeatureName = featureMatch[1].trim();
      const sizeStr = featureMatch[2]?.toLowerCase();
      if (sizeStr === "small" || sizeStr === "s") currentFeatureSize = "small";
      else if (sizeStr === "medium" || sizeStr === "m") currentFeatureSize = "medium";
      else if (sizeStr === "large" || sizeStr === "l") currentFeatureSize = "large";
      mode = "feature";
    }

    // Look for "Debug: slug-name" or "Debug Session: ..."
    const debugMatch = content.match(/Debug(?:\s+Session)?:\s*(\S+)(?:\s+\(([^)]+)\))?/i);
    if (debugMatch) {
      currentDebug = {
        slug: debugMatch[1].trim(),
        status: debugMatch[2]?.trim() || "investigating",
      };

      // Look for hypothesis
      const hypothesisMatch = content.match(/Hypothesis:\s*(.+?)(?:\n|$)/i);
      if (hypothesisMatch) {
        currentDebug.hypothesis = hypothesisMatch[1].trim();
      }

      mode = "debug";
    }

    // Look for "Quick: task name" or "Quick Task: ..."
    const quickMatch = content.match(/Quick(?:\s+Task)?:\s*(.+?)(?:\n|$)/i);
    if (quickMatch) {
      const quickName = quickMatch[1].trim();

      // Look for step info: "Step: X of Y"
      const stepMatch = content.match(/Step:\s*(\d+)\s*(?:of|\/)\s*(\d+)/i);

      currentQuick = {
        name: quickName,
        step: stepMatch ? parseInt(stepMatch[1]) : 1,
        totalSteps: stepMatch ? parseInt(stepMatch[2]) : 1,
      };

      mode = "quick";
    }

    return {
      currentFeatureName,
      currentFeatureSize,
      currentDebug,
      currentQuick,
      mode,
    };
  } catch {
    return { mode: "idle" };
  }
}

/**
 * Find and parse the current feature's PLAN.md
 */
async function parseCurrentFeature(cwd: string, featureName: string, size?: "small" | "medium" | "large"): Promise<CurrentFeature | undefined> {
  const featuresDir = join(cwd, ".planning", "features");

  try {
    // Try to find the feature directory
    const slug = toFeatureSlug(featureName);
    const featureDir = join(featuresDir, slug);

    // Check if directory exists
    try {
      await stat(featureDir);
    } catch {
      console.log(`[Enricher] Feature directory not found: ${featureDir}`);
      return undefined;
    }

    // Parse PLAN.md in the feature directory
    const planFile = join(featureDir, "PLAN.md");
    const steps = await parseSteps(planFile);

    // Count completed steps to find current step
    const completedCount = steps.filter(s => s.complete).length;
    const currentStep = completedCount + 1; // 1-based index of next incomplete step

    return {
      name: featureName,
      size,
      steps,
      currentStep: Math.min(currentStep, steps.length),
      totalSteps: steps.length,
    };
  } catch (error) {
    console.log(`[Enricher] Failed to parse current feature: ${error}`);
    return undefined;
  }
}

/**
 * Parse GSD (Get Shit Done) state from .planning/ files
 * New simplified structure: Roadmap → Features → Steps
 */
async function getGSDState(cwd: string): Promise<GSDState | undefined> {
  try {
    // Check if .planning/ exists
    try {
      await stat(join(cwd, ".planning"));
    } catch {
      // Not a GSD project
      return undefined;
    }

    // Parse files in parallel
    const [features, stateInfo] = await Promise.all([
      parseRoadmapFeatures(cwd),
      parseStateFile(cwd),
    ]);

    // If no features found and no state info, not a valid GSD project
    if (features.length === 0 && stateInfo.mode === "idle") {
      // Check if ROADMAP.md exists but couldn't be parsed
      try {
        await stat(join(cwd, ".planning", "ROADMAP.md"));
        console.log(`[Enricher] ROADMAP.md exists but no features found`);
      } catch {
        return undefined;
      }
    }

    // Calculate feature counts
    const featuresComplete = features.filter(f => f.status === "complete").length;
    const featuresTotal = features.length;

    // Parse current feature if in feature mode
    let currentFeature: CurrentFeature | undefined;
    if (stateInfo.mode === "feature" && stateInfo.currentFeatureName) {
      currentFeature = await parseCurrentFeature(
        cwd,
        stateInfo.currentFeatureName,
        stateInfo.currentFeatureSize
      );
    }

    // Count active debug/quick sessions (for now just 0/1 based on current state)
    const activeDebugSessions = stateInfo.currentDebug ? 1 : 0;
    const activeQuickTasks = stateInfo.currentQuick ? 1 : 0;

    const gsd: GSDState = {
      features,
      featuresComplete,
      featuresTotal,
      currentFeature,
      currentDebug: stateInfo.currentDebug,
      currentQuick: stateInfo.currentQuick,
      activeDebugSessions,
      activeQuickTasks,
      mode: stateInfo.mode,
    };

    console.log(`[Enricher] GSD state: ${featuresComplete}/${featuresTotal} features, mode=${stateInfo.mode}`);
    return gsd;
  } catch (error) {
    console.log(`[Enricher] Failed to parse GSD state: ${error}`);
    return {
      features: [],
      featuresComplete: 0,
      featuresTotal: 0,
      activeDebugSessions: 0,
      activeQuickTasks: 0,
      mode: "idle",
      parseError: `Failed to parse GSD files: ${error}`,
    };
  }
}
