#!/usr/bin/env bun
/**
 * Terminaut Daemon
 *
 * Watches ~/.terminaut/states/*.json for Claude Code state updates,
 * enriches them with git/GitHub/skills data, computes diffs,
 * and broadcasts to connected WebSocket clients.
 *
 * This offloads heavy work from terminaut-sync.sh and prevents
 * Terminaut.app from freezing during Claude Code activity.
 */

import { join } from "path";
import { writeFile } from "fs/promises";
import { StateWatcher } from "./watcher";
import { GSDWatcher } from "./gsd-watcher";
import { AgentWatcher } from "./agent-watcher";
import { enrichState } from "./enricher";
import { diffStates } from "./differ";
import type { SessionState, WebSocketMessage, AgentStatus } from "./types";

const PORT = 19876;
const HOME = process.env.HOME || "";
const STATES_DIR = join(HOME, ".terminaut", "states");

// Track connected clients and last known state per project
const clients = new Set<WebSocket>();
const lastStates = new Map<string, SessionState>();

// Track enrichment in progress to avoid duplicate work
const enrichmentInProgress = new Map<string, Promise<SessionState>>();

// Track current agents globally
let currentAgents: AgentStatus[] = [];

console.log(`
╔══════════════════════════════════════════════════════════════╗
║             Terminaut Daemon v1.0.0                          ║
║                                                              ║
║   WebSocket server for Terminaut state synchronization       ║
║   Watching: ${STATES_DIR.padEnd(43)}║
║   Port: ${PORT.toString().padEnd(52)}║
╚══════════════════════════════════════════════════════════════╝
`);

// Helper function to process state change (shared by state watcher and GSD watcher)
async function processStateChange(project: string, rawState: SessionState): Promise<SessionState | null> {
  // Check if enrichment is already in progress for this project
  let enrichPromise = enrichmentInProgress.get(project);
  if (!enrichPromise) {
    enrichPromise = enrichState(rawState);
    enrichmentInProgress.set(project, enrichPromise);
  }

  try {
    const enrichedState = await enrichPromise;
    enrichmentInProgress.delete(project);

    // Add agents for this project
    const projectPath = enrichedState.cwd?.replace(/^~/, HOME) || "";
    const projectAgents = agentWatcher.getAgentsForProject(projectPath);
    enrichedState.agents = projectAgents;

    const lastState = lastStates.get(project);
    const diff = diffStates(lastState ?? null, enrichedState);

    if (diff.hasChanges) {
      lastStates.set(project, enrichedState);
      broadcast(project, enrichedState, diff.changes);

      // Write enriched state back to file (so file-based fallback works)
      const stateFile = join(STATES_DIR, `project-${project}.json`);
      try {
        await writeFile(stateFile, JSON.stringify(enrichedState, null, 2));
      } catch (writeError) {
        console.error(`[Daemon] Failed to write enriched state for ${project}:`, writeError);
      }
    }

    return enrichedState;
  } catch (error) {
    enrichmentInProgress.delete(project);
    console.error(`[Daemon] Enrichment error for ${project}:`, error);
    return null;
  }
}

// Create GSD file watcher (watches .planning/ directories for active projects)
const gsdWatcher = new GSDWatcher({
  debounceMs: 100,
  onGSDChange: async (cwd: string) => {
    console.log(`[Daemon] GSD change detected in: ${cwd}`);

    // Find the project name for this cwd
    let projectName: string | undefined;
    for (const [name, state] of lastStates.entries()) {
      const stateCwd = state.cwd?.replace(/^~/, HOME);
      if (stateCwd === cwd) {
        projectName = name;
        break;
      }
    }

    if (!projectName) {
      console.log(`[Daemon] No active session for cwd: ${cwd}`);
      return;
    }

    // Re-enrich the state (which will re-parse GSD files)
    const currentState = lastStates.get(projectName);
    if (currentState) {
      await processStateChange(projectName, currentState);
    }
  },
});

// Create agent watcher (watches ~/.terminaut/agents/ for background agent status)
const agentWatcher = new AgentWatcher({
  debounceMs: 100,
  onAgentsChange: async (agents: AgentStatus[]) => {
    console.log(`[Daemon] Agents changed: ${agents.length} agent(s)`);
    currentAgents = agents;

    // Re-process all active sessions to include updated agents
    for (const [projectName, state] of lastStates.entries()) {
      await processStateChange(projectName, state);
    }
  },
});

// Create file watcher
const watcher = new StateWatcher({
  statesDir: STATES_DIR,
  debounceMs: 50,
  onStateChange: async (project, rawState) => {
    console.log(`[Daemon] State change: ${project}`);

    const enrichedState = await processStateChange(project, rawState);

    // Start watching GSD files for this project's cwd
    if (enrichedState) {
      const cwd = enrichedState.cwd?.replace(/^~/, HOME);
      if (cwd) {
        gsdWatcher.watchProject(cwd);
      }
    }
  },
});

// Broadcast to all connected clients
function broadcast(project: string, fullState: SessionState, changes: Partial<SessionState>): void {
  const timestamp = new Date().toISOString();

  // Send diff to existing clients (they already have full state)
  const diffMessage: WebSocketMessage = {
    type: "diff",
    project,
    diff: changes,
    timestamp,
  };

  const messageStr = JSON.stringify(diffMessage);
  let sentCount = 0;

  for (const client of clients) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(messageStr);
      sentCount++;
    }
  }

  if (sentCount > 0) {
    console.log(`[Daemon] Broadcast diff to ${sentCount} client(s) for project: ${project}`);
  }
}

// Send full state to a newly connected client
function sendFullState(client: WebSocket): void {
  for (const [project, state] of lastStates.entries()) {
    const message: WebSocketMessage = {
      type: "full",
      project,
      data: state,
      timestamp: new Date().toISOString(),
    };
    client.send(JSON.stringify(message));
  }
}

// Start WebSocket server
const server = Bun.serve({
  port: PORT,
  fetch(req, server) {
    // Upgrade to WebSocket
    const success = server.upgrade(req);
    if (success) {
      return undefined;
    }

    // HTTP fallback for health checks
    const url = new URL(req.url);
    if (url.pathname === "/health") {
      return new Response(
        JSON.stringify({
          status: "ok",
          clients: clients.size,
          projects: Array.from(lastStates.keys()),
          gsdWatched: gsdWatcher.getWatchedProjects(),
          agents: currentAgents.length,
          runningAgents: currentAgents.filter(a => a.status === "running").length,
          uptime: process.uptime(),
        }),
        { headers: { "Content-Type": "application/json" } }
      );
    }

    return new Response("Terminaut Daemon WebSocket Server. Connect via ws://localhost:19876", {
      status: 200,
    });
  },
  websocket: {
    open(ws) {
      clients.add(ws);
      console.log(`[Daemon] Client connected (total: ${clients.size})`);

      // Send connection acknowledgment
      const connectedMessage: WebSocketMessage = {
        type: "connected",
        project: "",
        timestamp: new Date().toISOString(),
      };
      ws.send(JSON.stringify(connectedMessage));

      // Send current state for all projects
      sendFullState(ws);
    },
    close(ws) {
      clients.delete(ws);
      console.log(`[Daemon] Client disconnected (total: ${clients.size})`);
    },
    message(ws, message) {
      // Handle ping/pong or requests for specific project state
      try {
        const data = JSON.parse(message.toString());
        if (data.type === "ping") {
          ws.send(JSON.stringify({ type: "pong", timestamp: new Date().toISOString() }));
        } else if (data.type === "requestState" && data.project) {
          const state = lastStates.get(data.project);
          if (state) {
            const msg: WebSocketMessage = {
              type: "full",
              project: data.project,
              data: state,
              timestamp: new Date().toISOString(),
            };
            ws.send(JSON.stringify(msg));
          }
        }
      } catch (error) {
        console.error("[Daemon] Invalid message:", error);
      }
    },
  },
});

// Start file watcher
await watcher.start();

// Start agent watcher
await agentWatcher.start();

// Periodic git refresh (every 3 seconds) - catches git commits made outside state file changes
setInterval(async () => {
  for (const [project, state] of lastStates.entries()) {
    if (clients.size > 0 && state.cwd) {
      await processStateChange(project, state);
    }
  }
}, 3000);

console.log(`[Daemon] WebSocket server listening on ws://localhost:${PORT}`);
console.log(`[Daemon] Health check available at http://localhost:${PORT}/health`);

// Graceful shutdown
process.on("SIGINT", () => {
  console.log("\n[Daemon] Shutting down...");
  watcher.stop();
  gsdWatcher.stop();
  agentWatcher.stop();
  server.stop();
  process.exit(0);
});

process.on("SIGTERM", () => {
  console.log("\n[Daemon] Received SIGTERM, shutting down...");
  watcher.stop();
  gsdWatcher.stop();
  agentWatcher.stop();
  server.stop();
  process.exit(0);
});
