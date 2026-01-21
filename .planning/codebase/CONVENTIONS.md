# Coding Conventions

**Analysis Date:** 2026-01-20

## Naming Patterns

**Files:**
- Swift: PascalCase for all files (e.g., `SessionState.swift`, `VitalsPanel.swift`)
- TypeScript: kebab-case for multi-word files, lowercase single words (e.g., `gsd-watcher.ts`, `enricher.ts`, `types.ts`)

**Functions:**
- Swift: camelCase with descriptive verb prefixes (`handleKeyEvent`, `setupControllerBindings`, `parseMessage`)
- TypeScript: camelCase, async functions named descriptively (`enrichState`, `parseRoadmapFeatures`, `getGitInfo`)

**Variables:**
- Swift: camelCase for properties and local variables (`displaySelectedIndex`, `isConnected`, `lastBPressTime`)
- TypeScript: camelCase, UPPER_SNAKE_CASE for constants (`HOME`, `PORT`, `STATES_DIR`)

**Types:**
- Swift: PascalCase for structs, classes, enums, protocols (`SessionState`, `ControllerButton`, `GSDState`)
- TypeScript: PascalCase for interfaces and type aliases (`SessionState`, `WebSocketMessage`, `GSDMode`)

**Enums:**
- Swift: PascalCase enum name, camelCase cases (`LaunchMode.continueSession`, `ControllerButton.rightPaddle`)
- TypeScript: String literal unions preferred over enums (`"complete" | "in_progress" | "pending"`)

## Code Style

**Formatting:**
- Swift: Standard Xcode formatting, 4-space indentation
- TypeScript: 2-space indentation, semicolons optional (mostly omitted)

**Line Length:**
- No strict enforcement, but lines generally kept under 120 characters
- Long function calls wrapped at logical break points

**Braces:**
- Swift: Opening brace on same line as declaration
- TypeScript: Opening brace on same line as declaration

## Import Organization

**Swift Order:**
1. System frameworks (`Foundation`, `SwiftUI`, `AppKit`, `Combine`)
2. Project modules (`GhosttyKit`)
3. No blank lines between import groups

**TypeScript Order:**
1. Node/Bun built-ins (`fs`, `path`)
2. Third-party packages (none currently used)
3. Local imports with explicit file extensions (`./types`, `./watcher`)

**Path Aliases:**
- None configured; relative imports used throughout

## Error Handling

**Swift Patterns:**
- Guard statements for early returns: `guard let window = NSApp.keyWindow else { return }`
- Optional chaining preferred: `state.contextPercent ?? 0`
- Try-catch for file operations with empty catch blocks when errors are acceptable
- Logging errors to console and file: `print("[StateWatcher] \(msg)")`

**TypeScript Patterns:**
- Try-catch blocks around async operations
- Return empty arrays/undefined on failure rather than throwing
- Console logging for errors: `console.error("[Enricher] Git info error:", error)`
- Empty catch blocks for expected failures (e.g., directory doesn't exist)

```typescript
// Typical error handling pattern
try {
  const content = await readFile(filePath, "utf-8");
  // process content
} catch {
  // Directory doesn't exist, return empty/undefined
  return undefined;
}
```

## Logging

**Framework:** Console (`print()` in Swift, `console.log()` in TypeScript)

**Patterns:**
- Prefix with component name in brackets: `[StateWatcher]`, `[Daemon]`, `[Enricher]`
- Include relevant context: `[Watcher] State change for project: ${project}`
- Emoji prefixes for controller events: `print("🎮 L bumper -> previousSession")`
- Debug values logged inline: `gitBranch=\(data.gitBranch ?? "nil")`

## Comments

**When to Comment:**
- MARK comments for section organization in Swift: `// MARK: - Controller Handling`
- Doc comments for public APIs and complex types
- Inline comments for non-obvious logic or workarounds

**JSDoc/TSDoc:**
- TypeScript uses `/** */` block comments for function documentation
- Swift uses `///` for documentation comments on types and functions

```swift
/// Coordinates Terminaut state - launcher vs session, active project, etc.
/// No longer manages windows - that's handled by SwiftUI in TerminautRootView
class TerminautCoordinator: ObservableObject {
```

```typescript
/**
 * Enrich a basic session state with git info, GitHub PRs, and skills.
 * This is the heavy lifting that was previously done in terminaut-sync.sh.
 */
export async function enrichState(state: SessionState): Promise<SessionState> {
```

## Function Design

**Size:**
- Functions kept focused on single responsibility
- Longer functions (100+ lines) broken into private helper methods
- Complex logic extracted into separate functions

**Parameters:**
- Swift: Named parameters with external/internal names when clarity needed
- TypeScript: Options objects for functions with many parameters

```typescript
export interface WatcherOptions {
  statesDir: string;
  debounceMs?: number;
  onStateChange: (project: string, state: SessionState) => void;
}
```

**Return Values:**
- Swift: Optionals for values that may not exist
- TypeScript: Explicit return types, `undefined` for missing data
- Arrays return empty `[]` rather than null on failure

## Module Design

**Exports:**
- TypeScript: Named exports preferred over default exports
- Interface/type exports alongside implementation exports

```typescript
export interface SessionState { ... }
export async function enrichState(state: SessionState): Promise<SessionState> { ... }
```

**Barrel Files:**
- Not used; direct imports from specific files

## Swift-Specific Patterns

**SwiftUI Views:**
- Main body computed property followed by subviews as computed properties
- Private helper functions below view code
- `#Preview` macros at bottom of file for SwiftUI previews

```swift
struct VitalsPanel: View {
    let state: SessionState

    var body: some View {
        // main view
    }

    private func vitalGauge(label: String, value: Double, color: Color) -> some View {
        // helper view
    }

    private var contextColor: Color {
        // computed property
    }
}
```

**Property Wrappers:**
- `@Published` for observable properties in classes
- `@State` for local view state
- `@ObservedObject` for external observable objects
- `@FocusState` for focus management

**Access Control:**
- `private` for implementation details
- Default (internal) for most properties/methods
- `static let shared` for singletons

**Combine:**
- Publisher subscriptions stored in `Set<AnyCancellable>`
- Cleanup in `deinit` or `onDisappear`

```swift
private var controllerCancellables = Set<AnyCancellable>()

controllerManager.$lastButtonPress
    .compactMap { $0 }
    .receive(on: DispatchQueue.main)
    .sink { [weak self] button in
        self?.handleControllerButton(button)
    }
    .store(in: &controllerCancellables)
```

## TypeScript-Specific Patterns

**Async/Await:**
- Async functions throughout for I/O operations
- `Promise.all` for parallel operations

```typescript
const [gitInfo, prs, skills, backgroundTasks, gsd] = await Promise.all([
    getGitInfo(cwd),
    getGitHubPRs(cwd),
    scanSkills(cwd),
    getBackgroundTasks(state),
    getGSDState(cwd),
]);
```

**Type Assertions:**
- Explicit type annotations on function parameters and returns
- `as const` for literal type narrowing
- Type guards for runtime checks

**Bun-Specific:**
- `Bun.spawn` for subprocess execution
- `Bun.serve` for WebSocket server
- `Bun.write` for file operations

## UI Conventions

**Color Scheme:**
- Dark theme: Black background (`Color.black`), white/gray text
- Accent colors: Cyan for selection, Green for active/success, Orange for warnings, Red for errors
- Opacity modifiers for subtle backgrounds: `.opacity(0.1)`, `.opacity(0.3)`

**Typography:**
- Monospaced fonts for TUI-style elements: `.system(size: 14, design: .monospaced)`
- System fonts for general UI with weight variations

**Spacing:**
- Consistent padding values: 4, 8, 12, 20, 40
- VStack/HStack spacing: 6, 8, 10, 12, 20, 24

**ASCII Art/Box Drawing:**
- `BoxDraw` enum for TUI-style borders: `─`, `│`, `┌`, `┐`, `└`, `┘`
- ASCII progress bars: `[████████░░░░░░░░]`
- Status characters: `[✓]`, `[>]`, `[ ]`, `[●]`

---

*Convention analysis: 2026-01-20*
