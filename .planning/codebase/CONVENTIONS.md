# Code Conventions

## Language-Specific Styles

### Zig (src/)
```zig
// snake_case for functions and variables
fn process_input(buffer: []u8) void { }
var terminal_state: TerminalState = .{};

// PascalCase for types
const TerminalConfig = struct {
    rows: u16,
    cols: u16,
};

// SCREAMING_CASE for constants
const MAX_BUFFER_SIZE = 4096;
```

### Swift (macos/)
```swift
// camelCase for functions and variables
func launchProject(_ project: Project) { }
var sessionState: SessionState = .empty

// PascalCase for types
struct SessionState: Codable {
    var model: String?
    var contextPercent: Double?
}

// Prefix with underscore for private
private var _coordinator: TerminautCoordinator?
```

### TypeScript (daemon/)
```typescript
// camelCase throughout
function enrichState(state: SessionState): Promise<SessionState> { }
const lastStates = new Map<string, SessionState>();

// PascalCase for types/interfaces
interface SessionState {
  projectName?: string;
  gitBranch?: string;
}
```

## File Organization

### Swift Files
- One primary type per file
- File named after primary type: `SessionState.swift`
- Extensions in same file or `{Type}+{Extension}.swift`
- Views in `Views/` or `Panels/` subdirectories

### Zig Files
- Module per directory with `mod.zig`
- Related functionality grouped in single file
- Tests at bottom of file or in `test/` subdirectory

## Error Handling

### Swift
```swift
// Use Result type for async operations
func loadProjects() -> Result<[Project], Error>

// Use optionals for nullable data
var gitBranch: String?

// Catch and log, don't crash
do {
    try operation()
} catch {
    log("Error: \(error)")
}
```

### TypeScript
```typescript
// Try-catch with fallback
try {
  const result = await gitCommand();
  return result;
} catch {
  return { exitCode: 1, stdout: "" };
}

// Return empty collections on error
async function getGitInfo(cwd: string): Promise<GitInfo> {
  try {
    // ...
  } catch (error) {
    console.error("[Enricher] Git info error:", error);
    return {};  // Empty object fallback
  }
}
```

## Logging

### Swift
```swift
// Print with prefix for filtering
print("[StateWatcher] \(msg)")
print("[Coordinator] Launching project: \(name)")
```

### TypeScript
```typescript
// Console with component prefix
console.log(`[Daemon] State change: ${project}`);
console.error(`[Enricher] Git info error:`, error);
```

## State Management Patterns

### SwiftUI
```swift
// @StateObject for owned state
@StateObject private var projectStore = ProjectStore()

// @ObservedObject for shared state
@ObservedObject var stateWatcher: SessionStateWatcher

// @Published for observable properties
@Published var state: SessionState = .empty
```

### Daemon
```typescript
// Map for caching
const lastStates = new Map<string, SessionState>();

// Set for connections
const clients = new Set<WebSocket>();
```

## Commit Messages

```
<type>: <short description>

<optional body>

Co-Authored-By: Claude <name> <noreply@anthropic.com>
```

Types: `feat`, `fix`, `docs`, `refactor`, `chore`, `test`

## Documentation

- `CLAUDE.md` in project root for AI instructions
- Inline comments for non-obvious logic
- Doc comments for public APIs (Swift: `///`, Zig: `///`)
