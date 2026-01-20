import { readdir, readFile, stat } from "fs/promises";
import { join, basename } from "path";
import type { SessionState, PullRequest, Skill, BackgroundTask, GSDState, Milestone, MilestoneInfo, PhaseInfo, TodoItem } from "./types";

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

  return {
    ...state,
    ...gitInfo,
    openPRs: prs,
    skills,
    backgroundTasks,
    gsd,
  };
}

function expandPath(path: string): string {
  if (path.startsWith("~")) {
    return join(HOME, path.slice(1));
  }
  return path;
}

interface GitInfo {
  gitBranch?: string;
  gitUncommitted?: number;
  gitAhead?: number;
  gitBehind?: number;
  gitLastCommit?: string;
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

    return {
      gitBranch,
      gitUncommitted,
      gitAhead,
      gitBehind,
      gitLastCommit,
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

async function scanSkills(cwd: string): Promise<Skill[]> {
  const skills: Skill[] = [];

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
        skills.push({ name, type: "command", scope, description });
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
          skills.push({ name: dir, type: "skill", scope, description });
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
        skills.push({ name, type: "agent", scope, description });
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
 * Parse GSD todos from .planning/todos/pending/ directory.
 * Each .md file becomes a todo item, with title from YAML frontmatter or filename.
 */
async function getGSDTodos(cwd: string): Promise<TodoItem[]> {
  const todosDir = join(cwd, ".planning", "todos", "pending");
  try {
    const files = await readdir(todosDir);
    return Promise.all(
      files.filter(f => f.endsWith(".md")).map(async (file) => {
        const content = await readFile(join(todosDir, file), "utf-8");
        // Try to extract title from YAML frontmatter
        const titleMatch = content.match(/^title:\s*(.+)$/m);
        const title = titleMatch?.[1]?.trim() ||
          // Fallback: derive from filename (remove date prefix, convert hyphens to spaces)
          file.replace(/^\d{4}-\d{2}-\d{2}-/, "").replace(".md", "").replace(/-/g, " ");
        return { content: title, status: "pending" as const };
      })
    );
  } catch {
    // Directory doesn't exist or can't be read
    return [];
  }
}

async function getBackgroundTasks(state: SessionState): Promise<BackgroundTask[]> {
  // Background tasks are already parsed from transcript by terminaut-sync.sh
  // We just pass them through (or we could re-parse the transcript here)
  return state.backgroundTasks || [];
}

/**
 * Detect GSD stage from status string
 */
function detectStage(status: string | undefined): string {
  if (!status) return "Unknown";
  const s = status.toLowerCase();
  if (s.includes("map")) return "Map";
  if (s.includes("init") || s.includes("question") || s.includes("research") || s.includes("requirement")) return "Init";
  if (s.includes("discuss")) return "Discuss";
  if (s.includes("plan")) return "Plan";
  if (s.includes("execute") || s.includes("progress")) return "Execute";
  if (s.includes("verify") || s.includes("complete")) return "Verify";
  return "Unknown";
}

/**
 * Format a date string as relative time (e.g., "5 minutes ago")
 */
function formatRelativeTime(dateStr: string): string {
  // Input: "2025-01-19" or "2025-01-19 - Description" or "2025-01-19 — Description"
  const dateMatch = dateStr.match(/^(\d{4}-\d{2}-\d{2})/);
  if (!dateMatch) return dateStr;

  const date = new Date(dateMatch[1] + "T00:00:00");
  const now = new Date();
  const diffMs = now.getTime() - date.getTime();
  const diffMins = Math.floor(diffMs / 60000);
  const diffHours = Math.floor(diffMs / 3600000);
  const diffDays = Math.floor(diffMs / 86400000);

  if (diffMins < 1) return "just now";
  if (diffMins < 60) return `${diffMins} minutes ago`;
  if (diffHours < 24) return `${diffHours} hours ago`;
  if (diffDays === 0) return "today";
  if (diffDays === 1) return "yesterday";
  return `${diffDays} days ago`;
}

/**
 * Convert phase name to directory slug (lowercase, hyphens)
 */
function toDirectorySlug(name: string): string {
  return name.toLowerCase().replace(/\s+/g, "-");
}

/**
 * Parse plan names from PLAN.md files in a phase directory
 */
async function parsePlanNames(cwd: string, phaseNumber: number, phaseName: string): Promise<string[]> {
  const phaseNumPadded = phaseNumber.toString().padStart(2, "0");
  const phaseSlug = toDirectorySlug(phaseName);
  const phaseDir = join(cwd, ".planning", "phases", `${phaseNumPadded}-${phaseSlug}`);

  try {
    const files = await readdir(phaseDir);
    // Filter for PLAN.md files: XX-YY-PLAN.md pattern
    const planFiles = files
      .filter(f => f.match(/^\d{2}-\d{2}-PLAN\.md$/))
      .sort(); // Sort alphabetically (which is also by plan number)

    const planNames: string[] = [];
    for (const file of planFiles) {
      const filePath = join(phaseDir, file);
      const name = await extractPlanName(filePath, file);
      planNames.push(name);
    }

    console.log(`[Enricher] Parsed ${planNames.length} plan names for phase ${phaseNumber}: ${phaseName}`);
    return planNames;
  } catch {
    // Directory doesn't exist or can't be read
    console.log(`[Enricher] No plans found for phase ${phaseNumber}: ${phaseName} (directory may not exist)`);
    return [];
  }
}

/**
 * Extract plan name from PLAN.md file's objective section
 */
async function extractPlanName(filePath: string, filename: string): Promise<string> {
  try {
    const content = await readFile(filePath, "utf-8");

    // Look for <objective> section and extract first line/sentence
    const objectiveMatch = content.match(/<objective>\s*([\s\S]*?)\s*<\/objective>/i);
    if (objectiveMatch) {
      const objectiveText = objectiveMatch[1].trim();
      // Get first line (up to newline)
      const firstLine = objectiveText.split("\n")[0].trim();
      // Clean up: remove trailing periods, truncate if too long
      const cleaned = firstLine.replace(/\.$/, "");
      if (cleaned.length > 0) {
        return cleaned.length > 80 ? cleaned.slice(0, 77) + "..." : cleaned;
      }
    }

    // Fallback: use filename without extension
    return filename.replace(".md", "");
  } catch {
    return filename.replace(".md", "");
  }
}

/**
 * Parse ROADMAP.md ## Milestones section for milestone list
 * Matches lines like: - [emoji] **vX.Y Name** - Phases X-Y (status)
 * Emoji to status: checkmark -> "complete", construction -> "current", clipboard -> "planned"
 */
async function parseMilestones(cwd: string): Promise<MilestoneInfo[]> {
  const roadmapFile = join(cwd, ".planning", "ROADMAP.md");
  const content = await readFile(roadmapFile, "utf-8");

  const milestones: MilestoneInfo[] = [];

  // Find ## Milestones section
  const milestonesMatch = content.match(/## Milestones\s*\n([\s\S]*?)(?=\n##|$)/);
  if (!milestonesMatch) {
    console.log(`[Enricher] No Milestones section found in ROADMAP.md`);
    return [];
  }

  const milestonesSection = milestonesMatch[1];

  // Match lines like: - ✅ **v1.0 MVP** - Phases 1-4 (shipped 2026-01-15)
  // Or: - 🚧 **v1.1 Security & Polish** - Phases 5-6 (current)
  // Or: - 📋 **v2.0 Future** - Phases 7-8 (planned)
  // Pattern: emoji then **vX.Y Name** then optional - Phases X-Y and optional (status/date)
  const milestoneRegex = /- (✅|🚧|📋|☑️|✓|⚡|📝)\s*\*\*v?([\d.]+)\s+([^*]+)\*\*(?:\s*[-–—]\s*[Pp]hases?\s*([\d-]+))?(?:\s*\(([^)]+)\))?/g;

  let match;
  while ((match = milestoneRegex.exec(milestonesSection)) !== null) {
    const emoji = match[1];
    const version = `v${match[2]}`;
    const name = match[3].trim();
    const phaseRange = match[4]?.trim() || "";
    const statusText = match[5]?.trim() || "";

    // Determine status from emoji
    let status: "complete" | "current" | "planned";
    if (emoji === "✅" || emoji === "☑️" || emoji === "✓") {
      status = "complete";
    } else if (emoji === "🚧" || emoji === "⚡") {
      status = "current";
    } else {
      status = "planned";
    }

    // Extract shipped date if present (for complete milestones)
    let shippedAt: string | undefined;
    if (status === "complete") {
      const dateMatch = statusText.match(/(\d{4}-\d{2}-\d{2})/);
      if (dateMatch) {
        shippedAt = dateMatch[1];
      }
    }

    milestones.push({
      version,
      name,
      status,
      phaseRange,
      shippedAt,
    });
  }

  console.log(`[Enricher] Parsed ${milestones.length} milestones from ROADMAP.md`);
  return milestones;
}

/**
 * Parse ROADMAP.md for phases list
 */
async function parseRoadmap(cwd: string): Promise<PhaseInfo[]> {
  const roadmapFile = join(cwd, ".planning", "ROADMAP.md");
  const content = await readFile(roadmapFile, "utf-8");

  const phases: PhaseInfo[] = [];
  // Match lines like: - [ ] **Phase 1: GSD Data Pipeline**
  // or: - [x] **Phase 1: GSD Data Pipeline**
  const phaseRegex = /- \[([ x])\] \*\*Phase (\d+): ([^*]+)\*\*/g;
  let match;
  while ((match = phaseRegex.exec(content)) !== null) {
    const isComplete = match[1] === 'x';
    phases.push({
      number: parseInt(match[2]),
      name: match[3].trim(),
      status: isComplete ? "complete" : "pending",
    });
  }

  // Parse plan names for all phases in parallel
  const phasesWithPlans = await Promise.all(
    phases.map(async (phase) => {
      const planNames = await parsePlanNames(cwd, phase.number, phase.name);
      return {
        ...phase,
        planNames,
      };
    })
  );

  return phasesWithPlans;
}

/**
 * Parse PROJECT.md for milestone info
 */
async function parseMilestone(cwd: string): Promise<Milestone | undefined> {
  const projectFile = join(cwd, ".planning", "PROJECT.md");
  const content = await readFile(projectFile, "utf-8");

  // Look for ## What This Is or ## Overview section
  const sectionMatch = content.match(/##\s+(?:What This Is|Overview)\s*\n([\s\S]*?)(?=\n##|\n---|\Z)/i);
  if (!sectionMatch) return undefined;

  const text = sectionMatch[1].trim();
  // First sentence or first ~80 chars as name
  const firstSentence = text.match(/^[^.!?]+[.!?]/)?.[0] || text.slice(0, 80);
  const rest = text.slice(firstSentence.length).trim();

  return {
    name: firstSentence.trim(),
    description: rest || firstSentence.trim(),
  };
}

/**
 * Parse GSD (Get Shit Done) state from .planning/ files
 * Reads STATE.md, ROADMAP.md, and PROJECT.md
 */
async function getGSDState(cwd: string): Promise<GSDState | undefined> {
  const gsd: GSDState = {};

  try {
    const stateFile = join(cwd, ".planning", "STATE.md");
    const content = await readFile(stateFile, "utf-8");

    // Parse "Phase: X of Y (Phase name)"
    const phaseMatch = content.match(/Phase:\s*(\d+)\s*of\s*(\d+)\s*\(([^)]+)\)/);
    if (phaseMatch) {
      gsd.phase = parseInt(phaseMatch[1]);
      gsd.totalPhases = parseInt(phaseMatch[2]);
      gsd.phaseName = phaseMatch[3].trim();
    }

    // Parse "Plan: A of B in current phase"
    const planMatch = content.match(/Plan:\s*(\d+)\s*of\s*(\d+)/);
    if (planMatch) {
      gsd.plan = parseInt(planMatch[1]);
      gsd.totalPlans = parseInt(planMatch[2]);
    }

    // Parse "Status: ..."
    const statusMatch = content.match(/Status:\s*(.+?)(?:\n|$)/);
    if (statusMatch) {
      gsd.status = statusMatch[1].trim();
    }

    // Parse "Progress: [░░░░░░░░░░] XX%"
    const progressMatch = content.match(/Progress:\s*\[.*?\]\s*(\d+)%/);
    if (progressMatch) {
      gsd.progress = parseInt(progressMatch[1]);
    }

    // Parse "Last activity: YYYY-MM-DD — What happened"
    const activityMatch = content.match(/Last activity:\s*(.+?)(?:\n|$)/);
    if (activityMatch) {
      gsd.lastActivity = activityMatch[1].trim();
    }

    // Parse "**Core value:** ..."
    const coreValueMatch = content.match(/\*\*Core value:\*\*\s*(.+?)(?:\n|$)/);
    if (coreValueMatch) {
      gsd.coreValue = coreValueMatch[1].trim();
    }

    // Only continue if we found at least some GSD data
    if (!gsd.phase && !gsd.status && gsd.progress === undefined) {
      return undefined;
    }

    // Add stage detection from status
    gsd.stage = detectStage(gsd.status);

    // Format lastActivity as relative time
    if (gsd.lastActivity) {
      gsd.lastActivity = formatRelativeTime(gsd.lastActivity);
    }

    // Parse additional files in parallel (catch errors individually)
    const [phases, milestone, todos, milestones] = await Promise.all([
      parseRoadmap(cwd).catch(() => undefined),
      parseMilestone(cwd).catch(() => undefined),
      getGSDTodos(cwd),
      parseMilestones(cwd).catch(() => []),
    ]);

    if (phases && phases.length > 0) {
      // Mark current phase based on gsd.phase
      gsd.phases = phases.map(p => ({
        ...p,
        status: p.number === gsd.phase ? "current" : p.status,
      }));
    }

    if (milestone) {
      gsd.milestone = milestone;
    }

    if (todos.length > 0) {
      gsd.todos = todos;
    }

    // Add milestones with fallback for pre-v1.0 projects
    if (milestones.length === 0 && gsd.milestone) {
      // Pre-v1.0 fallback: create single "current" milestone from existing milestone field
      gsd.milestones = [{
        version: "v1.0",
        name: gsd.milestone.name,
        status: "current",
        phaseRange: `1-${gsd.totalPhases || "?"}`,
      }];
    } else {
      gsd.milestones = milestones;
    }

    return gsd;
  } catch (error) {
    // STATE.md doesn't exist or can't be read
    // Check if this is a GSD project at all
    try {
      await stat(join(cwd, ".planning"));
      // .planning exists but STATE.md is missing or invalid
      gsd.parseError = `Failed to parse GSD files: ${error}`;
      return gsd;
    } catch {
      // Not a GSD project at all
      return undefined;
    }
  }
}
