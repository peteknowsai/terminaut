import { watch, type FSWatcher } from "fs";
import { readdir, readFile, stat, mkdir } from "fs/promises";
import { join, basename } from "path";
import type { AgentStatus } from "./types";

const HOME = process.env.HOME || "";
const AGENTS_DIR = join(HOME, ".terminaut", "agents");

export interface AgentWatcherOptions {
  debounceMs?: number;
  onAgentsChange: (agents: AgentStatus[]) => void;
}

/**
 * Watches ~/.terminaut/agents/ for agent status files.
 *
 * Agent files are JSON with the AgentStatus schema:
 * {
 *   "agentId": "unique-id",
 *   "project": "~/Projects/my-app",
 *   "description": "Implementing feature X",
 *   "status": "running",
 *   "progress": "3/5 features",
 *   "currentTask": "Writing tests",
 *   "startedAt": "2024-01-20T12:00:00Z"
 * }
 */
export class AgentWatcher {
  private debounceMs: number;
  private onAgentsChange: AgentWatcherOptions["onAgentsChange"];
  private watcher: FSWatcher | null = null;
  private debounceTimer?: Timer;
  private currentAgents: AgentStatus[] = [];

  constructor(options: AgentWatcherOptions) {
    this.debounceMs = options.debounceMs ?? 100;
    this.onAgentsChange = options.onAgentsChange;
  }

  /**
   * Start watching the agents directory.
   */
  async start(): Promise<void> {
    // Create agents directory if it doesn't exist
    try {
      await mkdir(AGENTS_DIR, { recursive: true });
    } catch (error) {
      console.error(`[AgentWatcher] Failed to create agents dir: ${error}`);
      return;
    }

    // Initial load
    await this.loadAgents();

    // Start watching
    try {
      this.watcher = watch(
        AGENTS_DIR,
        { persistent: true },
        (event, filename) => {
          // Only care about .json files
          if (!filename?.endsWith(".json")) return;
          this.handleChange();
        }
      );

      console.log(`[AgentWatcher] Watching: ${AGENTS_DIR}`);
    } catch (error) {
      console.error(`[AgentWatcher] Failed to watch: ${error}`);
    }
  }

  /**
   * Stop watching.
   */
  stop(): void {
    if (this.debounceTimer) {
      clearTimeout(this.debounceTimer);
    }
    if (this.watcher) {
      this.watcher.close();
      this.watcher = null;
    }
    console.log("[AgentWatcher] Stopped");
  }

  /**
   * Get current agents.
   */
  getAgents(): AgentStatus[] {
    return this.currentAgents;
  }

  /**
   * Get agents for a specific project path.
   */
  getAgentsForProject(projectPath: string): AgentStatus[] {
    const normalizedPath = projectPath.replace(/^~/, HOME);
    return this.currentAgents.filter(a => {
      const agentPath = a.project.replace(/^~/, HOME);
      return agentPath === normalizedPath;
    });
  }

  /**
   * Handle file change with debouncing.
   */
  private handleChange(): void {
    if (this.debounceTimer) {
      clearTimeout(this.debounceTimer);
    }

    this.debounceTimer = setTimeout(async () => {
      await this.loadAgents();
    }, this.debounceMs);
  }

  /**
   * Load all agent status files.
   */
  private async loadAgents(): Promise<void> {
    try {
      const files = await readdir(AGENTS_DIR);
      const agents: AgentStatus[] = [];

      for (const file of files) {
        if (!file.endsWith(".json")) continue;

        const filePath = join(AGENTS_DIR, file);
        try {
          const content = await readFile(filePath, "utf-8");
          const agent = JSON.parse(content) as AgentStatus;

          // Validate required fields
          if (agent.agentId && agent.project && agent.status && agent.startedAt) {
            agents.push(agent);
          } else {
            console.log(`[AgentWatcher] Invalid agent file: ${file}`);
          }
        } catch (error) {
          console.log(`[AgentWatcher] Failed to parse ${file}: ${error}`);
        }
      }

      // Sort by startedAt (newest first)
      agents.sort((a, b) => {
        return new Date(b.startedAt).getTime() - new Date(a.startedAt).getTime();
      });

      // Check if agents changed
      const changed = JSON.stringify(agents) !== JSON.stringify(this.currentAgents);
      if (changed) {
        this.currentAgents = agents;
        console.log(`[AgentWatcher] Loaded ${agents.length} agent(s)`);
        this.onAgentsChange(agents);
      }
    } catch (error) {
      console.error(`[AgentWatcher] Failed to load agents: ${error}`);
    }
  }
}
