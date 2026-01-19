# Testing

## Zig Tests

### Running Tests
```bash
# Run all tests
zig build test

# Run specific test filter
zig build test -Dtest-filter=terminal

# Run with verbose output
zig build test -- --verbose
```

### Test Structure
Tests are inline in source files using Zig's built-in testing:

```zig
// In src/terminal/parser.zig
test "parse escape sequence" {
    var parser = Parser.init();
    const result = parser.feed("\x1b[1;2H");
    try std.testing.expectEqual(result.row, 1);
    try std.testing.expectEqual(result.col, 2);
}
```

### Test Location
- Unit tests: Bottom of source file
- Integration tests: `src/test/` directory
- Build tests: `build.zig` test targets

## Swift Tests

### No Formal Test Suite Yet
The Terminaut Swift code doesn't have a formal test suite. Testing is primarily:
- Manual testing via `zig build run`
- Log output verification
- Visual inspection of UI

### Potential Test Areas
- `ProjectStore` persistence
- `SessionState` JSON parsing
- `SessionStateWatcher` WebSocket handling

## Daemon Tests

### No Formal Test Suite Yet
The daemon TypeScript code lacks formal tests. Could add:
- Unit tests for `enricher.ts` functions
- Integration tests for WebSocket server
- Mock tests for git/gh CLI calls

### Manual Testing
```bash
# Start daemon
launchctl start com.peteknowsai.terminaut-daemon

# Check health
curl http://localhost:19876/health

# Watch logs
tail -f /tmp/terminaut-daemon.log

# Trigger state change
touch ~/.terminaut/states/project-terminaut-ghostty.json
```

## Integration Testing

### Full Stack Test
```bash
# 1. Build everything
./scripts/bump-version.sh && zig build -Doptimize=ReleaseFast

# 2. Install to /Applications
cp -R zig-out/Terminaut.app /Applications/

# 3. Rebuild daemon
cd daemon && ./install.sh

# 4. Launch app
open /Applications/Terminaut.app

# 5. Verify:
#    - Launcher shows project grid
#    - Selecting project opens Claude Code
#    - Control panel shows git info
#    - No UI freezing during Claude activity
```

### Daemon Testing
```bash
# 1. Check daemon health
curl -s http://localhost:19876/health | jq

# 2. Verify WebSocket clients
# Should show clients: 1 when Terminaut connected

# 3. Check state enrichment
cat ~/.terminaut/states/project-terminaut-ghostty.json | jq '{gitBranch, skills: (.skills | length)}'

# 4. Verify git data populated (not null)
```

## Coverage

No formal coverage tracking. Priority areas for future testing:
1. **State parsing** - JSON handling edge cases
2. **Git enrichment** - Various repo states
3. **WebSocket** - Connection/reconnection
4. **View updates** - SwiftUI state propagation

## Test Data

### Sample State File
```json
{
  "projectName": "test-project",
  "cwd": "~/Projects/test",
  "model": "Claude Opus 4.5",
  "contextPercent": 45,
  "gitBranch": "main",
  "gitUncommitted": 3,
  "todos": [
    {"content": "Fix bug", "status": "in_progress", "activeForm": "Fixing bug"}
  ]
}
```

### Test Commands
```bash
# Write test state
echo '{"projectName":"test","cwd":"~/Projects/terminaut-ghostty"}' > ~/.terminaut/states/project-test.json

# Verify enrichment after 2 seconds
sleep 2 && cat ~/.terminaut/states/project-test.json | jq
```
