# External Integrations

## Claude Code

**Type**: Subprocess (terminal command)
**Location**: Spawned by `TerminalController`

```swift
// In TerminautCoordinator.launchProject()
config.command = "/Users/pete/.local/bin/claude"
config.workingDirectory = project.path
```

### Statusline Hook
Claude Code's `statusLine` hook triggers `terminaut-sync.sh`:
- Receives JSON with context window, model, todos, etc.
- Writes to `~/.terminaut/states/project-{name}.json`
- Configured in `~/.claude/settings.json`

## GitHub (via `gh` CLI)

**Type**: CLI subprocess
**Location**: `daemon/src/enricher.ts`

```typescript
// Fetch PRs for peteknowsai repos
await runCommand("gh", [
  "pr", "list", "--repo", repoPath,
  "--state", "open", "--limit", "10",
  "--json", "number,title,author,isDraft,updatedAt"
]);
```

**Requires**: `gh` CLI authenticated

## Git

**Type**: CLI subprocess
**Location**: `daemon/src/enricher.ts`

```typescript
// Get branch, uncommitted count, ahead/behind
await runGit(cwd, ["branch", "--show-current"]);
await runGit(cwd, ["status", "--porcelain"]);
await runGit(cwd, ["rev-list", "HEAD..origin/main", "--count"]);
```

## Claude Usage API

**Type**: HTTP API (via Cloudflare Worker proxy)
**Location**: `config/terminaut-sync.sh`

```bash
USAGE_WORKER_URL="https://claude-usage-proxy.peteknowsai.workers.dev?key=${USAGE_KEY}"
curl -s --max-time 1 "$USAGE_WORKER_URL"
```

**Returns**: Weekly usage percentage, reset timestamp
**Cache**: `~/.claude/usage-cache.json` (5 min TTL)

## Sparkle (Auto-Updates)

**Type**: Framework
**Location**: `macos/Sources/Ghostty/Ghostty.App.swift`

Auto-update framework for macOS apps. Currently configured but may need update server setup.

## No Database

Terminaut uses file-based persistence only:
- `~/.terminaut/projects.json` - Project list
- `~/.terminaut/states/*.json` - Session state
- `~/.terminaut/config.json` - User config

## Integration Diagram

```
┌─────────────────────────────────────────────────────────┐
│                    Terminaut                            │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ┌─────────────┐         ┌─────────────────────────┐   │
│  │   Terminal  │────────▶│   Claude Code           │   │
│  │   (Ghostty) │         │   (subprocess)          │   │
│  └─────────────┘         └──────────┬──────────────┘   │
│                                     │                   │
│                          statusLine hook                │
│                                     │                   │
│                                     ▼                   │
│  ┌─────────────────────────────────────────────────┐   │
│  │              terminaut-sync.sh                  │   │
│  │                                                 │   │
│  │   ┌─────────────┐    ┌──────────────────┐      │   │
│  │   │ Parse JSON  │───▶│ Write state file │      │   │
│  │   └─────────────┘    └──────────────────┘      │   │
│  │                                                 │   │
│  │   ┌─────────────────────────────────────┐      │   │
│  │   │ Usage API (Cloudflare Worker)       │      │   │
│  │   │ → Weekly quota percentage           │      │   │
│  │   └─────────────────────────────────────┘      │   │
│  └─────────────────────────────────────────────────┘   │
│                          │                              │
│                          ▼                              │
│  ┌─────────────────────────────────────────────────┐   │
│  │           terminaut-daemon                      │   │
│  │                                                 │   │
│  │   ┌───────────┐  ┌────────────┐  ┌──────────┐  │   │
│  │   │ Git CLI   │  │ GitHub CLI │  │ Skill    │  │   │
│  │   │ (branch,  │  │ (PRs for   │  │ Scanner  │  │   │
│  │   │  status)  │  │  user)     │  │          │  │   │
│  │   └───────────┘  └────────────┘  └──────────┘  │   │
│  └─────────────────────────────────────────────────┘   │
│                                                         │
└─────────────────────────────────────────────────────────┘
```
