import type { SessionState, StateDiff, TodoItem, PullRequest, BackgroundTask, Skill, GSDState } from "./types";

/**
 * Compare two session states and return only the changed fields.
 * Deep compares arrays by serializing them.
 */
export function diffStates(oldState: SessionState | null, newState: SessionState): StateDiff {
  if (!oldState) {
    return {
      hasChanges: true,
      changes: newState,
    };
  }

  const changes: Partial<SessionState> = {};
  let hasChanges = false;

  // Compare scalar fields
  const scalarFields: (keyof SessionState)[] = [
    "projectName",
    "model",
    "version",
    "cwd",
    "contextPercent",
    "quotaPercent",
    "quotaResetsAt",
    "gitBranch",
    "gitUncommitted",
    "gitAhead",
    "gitBehind",
    "gitLastCommit",
    "timestamp",
  ];

  for (const field of scalarFields) {
    if (oldState[field] !== newState[field]) {
      (changes as Record<string, unknown>)[field] = newState[field];
      hasChanges = true;
    }
  }

  // Compare context breakdown (deep compare)
  if (!deepEqual(oldState.context, newState.context)) {
    changes.context = newState.context;
    hasChanges = true;
  }

  // Compare GSD state (deep compare)
  if (!deepEqual(oldState.gsd, newState.gsd)) {
    changes.gsd = newState.gsd;
    hasChanges = true;
  }

  // Compare arrays by serialization
  if (!arrayEqual(oldState.todos, newState.todos)) {
    changes.todos = newState.todos;
    hasChanges = true;
  }

  if (!arrayEqual(oldState.openPRs, newState.openPRs)) {
    changes.openPRs = newState.openPRs;
    hasChanges = true;
  }

  if (!arrayEqual(oldState.backgroundTasks, newState.backgroundTasks)) {
    changes.backgroundTasks = newState.backgroundTasks;
    hasChanges = true;
  }

  if (!arrayEqual(oldState.skills, newState.skills)) {
    changes.skills = newState.skills;
    hasChanges = true;
  }

  if (!arrayEqual(oldState.usedCommands, newState.usedCommands)) {
    changes.usedCommands = newState.usedCommands;
    hasChanges = true;
  }

  return { hasChanges, changes };
}

function deepEqual(a: unknown, b: unknown): boolean {
  if (a === b) return true;
  if (a === null || b === null) return a === b;
  if (a === undefined || b === undefined) return a === b;
  return JSON.stringify(a) === JSON.stringify(b);
}

function arrayEqual<T>(a: T[] | undefined, b: T[] | undefined): boolean {
  if (!a && !b) return true;
  if (!a || !b) return false;
  if (a.length !== b.length) return false;
  return JSON.stringify(a) === JSON.stringify(b);
}

/**
 * Apply a diff to an existing state
 */
export function applyDiff(state: SessionState, diff: Partial<SessionState>): SessionState {
  return { ...state, ...diff };
}
