import { watch, type FSWatcher } from "fs";
import { readdir, readFile, stat } from "fs/promises";
import { join } from "path";
import type { SessionState } from "./types";

export interface WatcherOptions {
  statesDir: string;
  debounceMs?: number;
  onStateChange: (project: string, state: SessionState) => void;
}

interface WatchedFile {
  path: string;
  lastModified: number;
  debounceTimer?: Timer;
}

export class StateWatcher {
  private statesDir: string;
  private debounceMs: number;
  private onStateChange: WatcherOptions["onStateChange"];
  private watcher: FSWatcher | null = null;
  private watchedFiles: Map<string, WatchedFile> = new Map();

  constructor(options: WatcherOptions) {
    this.statesDir = options.statesDir;
    this.debounceMs = options.debounceMs ?? 50;
    this.onStateChange = options.onStateChange;
  }

  async start(): Promise<void> {
    // Ensure directory exists
    await Bun.write(join(this.statesDir, ".keep"), "");

    // Initial scan of existing files
    await this.scanDirectory();

    // Watch for changes
    this.watcher = watch(this.statesDir, { persistent: true }, (eventType, filename) => {
      if (!filename || !filename.endsWith(".json")) return;
      if (filename.endsWith(".tmp.json") || filename.includes(".tmp.")) return;

      const filePath = join(this.statesDir, filename);
      this.handleFileChange(filePath, filename);
    });

    console.log(`[Watcher] Started watching: ${this.statesDir}`);
  }

  stop(): void {
    if (this.watcher) {
      this.watcher.close();
      this.watcher = null;
    }

    // Clear all debounce timers
    for (const watched of this.watchedFiles.values()) {
      if (watched.debounceTimer) {
        clearTimeout(watched.debounceTimer);
      }
    }
    this.watchedFiles.clear();

    console.log("[Watcher] Stopped");
  }

  private async scanDirectory(): Promise<void> {
    try {
      const files = await readdir(this.statesDir);
      for (const filename of files) {
        if (!filename.endsWith(".json") || filename.startsWith(".")) continue;
        if (filename.endsWith(".tmp.json") || filename.includes(".tmp.")) continue;

        const filePath = join(this.statesDir, filename);
        await this.readAndEmit(filePath, filename);
      }
    } catch (error) {
      console.error("[Watcher] Error scanning directory:", error);
    }
  }

  private handleFileChange(filePath: string, filename: string): void {
    const watched = this.watchedFiles.get(filePath);

    // Clear existing debounce timer
    if (watched?.debounceTimer) {
      clearTimeout(watched.debounceTimer);
    }

    // Set new debounce timer
    const timer = setTimeout(async () => {
      await this.readAndEmit(filePath, filename);
    }, this.debounceMs);

    this.watchedFiles.set(filePath, {
      path: filePath,
      lastModified: Date.now(),
      debounceTimer: timer,
    });
  }

  private async readAndEmit(filePath: string, filename: string): Promise<void> {
    try {
      const stats = await stat(filePath);
      const watched = this.watchedFiles.get(filePath);

      // Skip if file hasn't actually changed
      if (watched && stats.mtimeMs <= watched.lastModified) {
        return;
      }

      const content = await readFile(filePath, "utf-8");
      const state: SessionState = JSON.parse(content);

      // Extract project name from filename (project-{name}.json)
      const match = filename.match(/^project-(.+)\.json$/);
      const project = match?.[1] ?? filename.replace(".json", "");

      // Update watched file tracking
      this.watchedFiles.set(filePath, {
        path: filePath,
        lastModified: stats.mtimeMs,
      });

      console.log(`[Watcher] State change for project: ${project}`);
      this.onStateChange(project, state);
    } catch (error) {
      // File might be in the middle of being written
      if ((error as NodeJS.ErrnoException).code !== "ENOENT") {
        console.error(`[Watcher] Error reading ${filePath}:`, error);
      }
    }
  }
}
