// Shared types between daemon and Swift client

export interface TodoItem {
  content: string;
  status: "pending" | "in_progress" | "completed";
  activeForm?: string;
}

export interface PullRequest {
  number: number;
  title: string;
  author?: string;
  isDraft?: boolean;
  updatedAt?: string;
  state?: "open" | "closed" | "merged";
  closedAt?: string;
}

export interface BackgroundTask {
  sessionId: string;
  description: string;
  webUrl: string;
  status?: "running" | "completed";
  startedAt?: string;
}

export interface Skill {
  name: string;
  type: "command" | "skill" | "agent";
  scope: "system" | "project";
  description?: string;
}

export interface ContextBreakdown {
  totalInputTokens?: number;
  totalOutputTokens?: number;
  maxTokens?: number;
  usedPercent?: number;
  remainingPercent?: number;
  currentInput?: number;
  currentOutput?: number;
  cacheCreation?: number;
  cacheRead?: number;
}

export interface Milestone {
  name: string;
  description: string;
}

export interface MilestoneInfo {
  version: string;      // "v1.0", "v1.1", "v2.0"
  name: string;         // "MVP", "Security & Polish"
  status: "complete" | "current" | "planned";
  phaseRange: string;   // "1-4", "5-6"
  shippedAt?: string;   // "2026-01-15" (for complete milestones)
}

export interface PhaseInfo {
  number: number;
  name: string;
  status: "pending" | "current" | "complete";
  planCount?: number;
  plansComplete?: number;
  planNames?: string[];
}

export interface GSDState {
  // Existing fields
  phase?: number;
  totalPhases?: number;
  phaseName?: string;
  plan?: number;
  totalPlans?: number;
  status?: string;  // "Ready to plan" | "Planning" | "Ready to execute" | "In progress" | "Phase complete"
  progress?: number; // 0-100
  lastActivity?: string;  // Formatted as relative time (e.g., "5 minutes ago")
  coreValue?: string;

  // NEW fields
  stage?: string;           // "Map" | "Init" | "Discuss" | "Plan" | "Execute" | "Verify" | "Unknown"
  milestone?: Milestone;    // From PROJECT.md "What This Is" section
  parseError?: string;      // Surface parsing failures to UI
  phases?: PhaseInfo[];     // List of all phases from ROADMAP.md
  todos?: TodoItem[];       // GSD todos from .planning/todos/pending/
  milestones?: MilestoneInfo[];  // List of all milestones from ROADMAP.md
}

export interface SessionState {
  projectName?: string;
  model?: string;
  version?: string;
  cwd?: string;
  contextPercent?: number;
  quotaPercent?: number;
  quotaResetsAt?: string;
  gitBranch?: string;
  gitUncommitted?: number;
  gitAhead?: number;
  gitBehind?: number;
  gitLastCommit?: string;
  todos?: TodoItem[];
  openPRs?: PullRequest[];
  backgroundTasks?: BackgroundTask[];
  skills?: Skill[];
  usedCommands?: string[];
  context?: ContextBreakdown;
  gsd?: GSDState;
  timestamp?: string;
}

// WebSocket message types
export type MessageType = "full" | "diff" | "connected";

export interface WebSocketMessage {
  type: MessageType;
  project: string;
  data?: SessionState;
  diff?: Partial<SessionState>;
  timestamp: string;
}

// Diff result from comparing two states
export interface StateDiff {
  hasChanges: boolean;
  changes: Partial<SessionState>;
}
