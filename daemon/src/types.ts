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

/**
 * Status of a background agent written to ~/.terminaut/agents/{agentId}.json
 * Agents write their status here and the daemon watches for changes
 */
export interface AgentStatus {
  agentId: string;
  project: string;  // Project path (e.g., ~/Projects/my-app)
  description: string;  // Human-readable description of what the agent is doing
  status: "running" | "completed" | "failed" | "paused";
  progress?: string;  // e.g., "3/5 features complete"
  currentTask?: string;  // Current task being worked on
  startedAt: string;  // ISO timestamp
  completedAt?: string;  // ISO timestamp (set when status != running)
  error?: string;  // Error message if status == failed
}

export interface Skill {
  name: string;
  type: "command" | "skill" | "agent" | "tool";
  scope: "system" | "project";
  origin: "builtin" | "custom";  // builtin = comes with Claude Code, custom = user-added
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

// GSD Feature info from ROADMAP.md
// Status markers: ✓ (complete), ◆ (in_progress), ○ (pending)
export interface FeatureInfo {
  name: string;
  status: "complete" | "in_progress" | "pending";
  size?: "small" | "medium" | "large";
}

// GSD Step info from PLAN.md
// Status markers: [x] (complete), [ ] (pending)
export interface StepInfo {
  name: string;
  complete: boolean;
}

// Current feature being worked on
export interface CurrentFeature {
  name: string;
  size?: "small" | "medium" | "large";
  steps: StepInfo[];
  currentStep: number;
  totalSteps: number;
}

// Debug session state
export interface DebugSession {
  slug: string;
  status: string;
  hypothesis?: string;
}

// Quick task state
export interface QuickTask {
  name: string;
  step: number;
  totalSteps: number;
}

// GSD mode
export type GSDMode = "feature" | "debug" | "quick" | "idle";

export interface GSDState {
  // Roadmap features
  features: FeatureInfo[];
  featuresComplete: number;
  featuresTotal: number;

  // Current feature (from STATE.md + features/*/PLAN.md)
  currentFeature?: CurrentFeature;

  // Debug mode (from STATE.md)
  currentDebug?: DebugSession;

  // Quick mode (from STATE.md)
  currentQuick?: QuickTask;

  // Counts
  activeDebugSessions: number;
  activeQuickTasks: number;

  // Mode
  mode: GSDMode;

  // Error handling
  parseError?: string;
}

export interface SessionState {
  projectName?: string;
  model?: string;
  version?: string;
  cwd?: string;
  transcriptPath?: string;
  contextPercent?: number;
  contextTokens?: number;
  contextMaxTokens?: number;
  quotaPercent?: number;
  quotaResetsAt?: string;
  gitBranch?: string;
  gitUncommitted?: number;
  gitAhead?: number;
  gitBehind?: number;
  gitLastCommit?: string;
  commitsThisWeek?: number;
  todos?: TodoItem[];
  openPRs?: PullRequest[];
  backgroundTasks?: BackgroundTask[];
  skills?: Skill[];
  usedCommands?: string[];
  context?: ContextBreakdown;
  gsd?: GSDState;
  timestamp?: string;
  toolCallCount?: number;
  agents?: AgentStatus[];  // Background agents running for this project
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
