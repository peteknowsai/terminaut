import { watch, type FSWatcher } from "fs";
import { stat } from "fs/promises";
import { join, basename } from "path";

export interface GSDWatcherOptions {
  debounceMs?: number;
  onGSDChange: (cwd: string) => void;
}

interface WatchedProject {
  cwd: string;
  watcher: FSWatcher;
  debounceTimer?: Timer;
  lastModified: number;
}

export class GSDWatcher {
  private debounceMs: number;
  private onGSDChange: GSDWatcherOptions["onGSDChange"];
  private watchedProjects: Map<string, WatchedProject> = new Map();

  constructor(options: GSDWatcherOptions) {
    this.debounceMs = options.debounceMs ?? 100;
    this.onGSDChange = options.onGSDChange;
  }

  /**
   * Start watching a project's .planning/ directory.
   * Called when session state arrives with a cwd.
   */
  async watchProject(cwd: string): Promise<void> {
    // Skip if already watching
    if (this.watchedProjects.has(cwd)) {
      return;
    }

    const planningDir = join(cwd, ".planning");

    // Check if .planning/ exists
    try {
      const stats = await stat(planningDir);
      if (!stats.isDirectory()) {
        console.log(`[GSDWatcher] Not a directory: ${planningDir}`);
        return;
      }
    } catch {
      // .planning/ doesn't exist - not a GSD project
      console.log(`[GSDWatcher] No .planning/ in ${cwd}`);
      return;
    }

    // Start watching with recursive option
    try {
      const watcher = watch(
        planningDir,
        { recursive: true, persistent: true },
        (event, relativePath) => {
          // Only care about .md files
          if (!relativePath?.endsWith(".md")) return;

          // Key GSD files trigger state refresh (new simplified structure)
          const filename = basename(relativePath);
          const isKeyFile = ["STATE.md", "ROADMAP.md"].includes(filename);

          // Feature PLAN.md files also trigger refresh (path is relative to .planning/)
          // Matches: features/{feature-name}/PLAN.md
          const isFeaturePlan = relativePath.includes("features/") && filename === "PLAN.md";

          if (!isKeyFile && !isFeaturePlan) return;

          this.handleFileChange(cwd);
        }
      );

      this.watchedProjects.set(cwd, {
        cwd,
        watcher,
        lastModified: Date.now(),
      });

      console.log(`[GSDWatcher] Watching: ${planningDir}`);

      // Trigger initial read
      this.onGSDChange(cwd);
    } catch (error) {
      console.error(`[GSDWatcher] Failed to watch ${planningDir}:`, error);
    }
  }

  /**
   * Stop watching a project (called when session ends).
   */
  unwatchProject(cwd: string): void {
    const watched = this.watchedProjects.get(cwd);
    if (!watched) return;

    if (watched.debounceTimer) {
      clearTimeout(watched.debounceTimer);
    }
    watched.watcher.close();
    this.watchedProjects.delete(cwd);

    console.log(`[GSDWatcher] Stopped watching: ${cwd}`);
  }

  /**
   * Stop all watchers (called on daemon shutdown).
   */
  stop(): void {
    for (const [cwd, watched] of this.watchedProjects.entries()) {
      if (watched.debounceTimer) {
        clearTimeout(watched.debounceTimer);
      }
      watched.watcher.close();
    }
    this.watchedProjects.clear();
    console.log("[GSDWatcher] Stopped all watchers");
  }

  /**
   * Handle file change with debouncing.
   */
  private handleFileChange(cwd: string): void {
    const watched = this.watchedProjects.get(cwd);
    if (!watched) return;

    // Clear existing debounce timer
    if (watched.debounceTimer) {
      clearTimeout(watched.debounceTimer);
    }

    // Set new debounce timer
    watched.debounceTimer = setTimeout(() => {
      console.log(`[GSDWatcher] GSD file changed in: ${cwd}`);
      this.onGSDChange(cwd);
    }, this.debounceMs);

    watched.lastModified = Date.now();
  }

  /**
   * Get list of currently watched projects.
   */
  getWatchedProjects(): string[] {
    return Array.from(this.watchedProjects.keys());
  }
}
