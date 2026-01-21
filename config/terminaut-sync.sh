#!/bin/bash
# Terminaut Sync - LIGHTWEIGHT version
# Parses Claude Code statusline data and writes basic state
# Heavy lifting (git, GitHub PRs, skills) is done by terminaut-daemon
#
# Runs on every Claude Code prompt via statusLine hook

# Ensure PATH includes common tool locations
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

input=$(cat)

# ---- detect jq ----
HAS_JQ=0
if command -v jq >/dev/null 2>&1; then
  HAS_JQ=1
fi

# ---- color helpers ----
use_color=1
[ -n "$NO_COLOR" ] && use_color=0

dir_color() { [ "$use_color" -eq 1 ] && printf '\033[38;5;117m'; }
model_color() { [ "$use_color" -eq 1 ] && printf '\033[38;5;147m'; }
version_color() { [ "$use_color" -eq 1 ] && printf '\033[38;5;249m'; }
rst() { [ "$use_color" -eq 1 ] && printf '\033[0m'; }

# ---- extract basic data ----
if [ "$HAS_JQ" -eq 1 ]; then
  current_dir=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // "~"' 2>/dev/null | sed "s|^$HOME|~|g")
  model_name=$(echo "$input" | jq -r '.model.display_name // "Claude"' 2>/dev/null)
  cc_version=$(echo "$input" | jq -r '.version // ""' 2>/dev/null)

  # Context window calculation
  usage_obj=$(echo "$input" | jq '.context_window.current_usage // empty' 2>/dev/null)
  context_size=$(echo "$input" | jq -r '.context_window.context_window_size // 200000' 2>/dev/null)
  context_pct=0

  if [ -n "$usage_obj" ] && [ "$usage_obj" != "null" ]; then
    input_tokens=$(echo "$usage_obj" | jq -r '.input_tokens // 0' 2>/dev/null)
    cache_creation=$(echo "$usage_obj" | jq -r '.cache_creation_input_tokens // 0' 2>/dev/null)
    cache_read=$(echo "$usage_obj" | jq -r '.cache_read_input_tokens // 0' 2>/dev/null)
    total_current=$((input_tokens + cache_creation + cache_read))

    if [ "$total_current" -gt 0 ] && [ "$context_size" -gt 0 ]; then
      # Raw percentage - daemon will override with accurate value from transcript
      context_pct=$(( total_current * 100 / context_size ))
    fi
  fi
else
  current_dir="~"
  model_name="Claude"
  cc_version=""
  context_pct=0
fi

# ---- weekly usage from cache (lightweight - just reads cache) ----
weekly_pct=""
usage_cache="$HOME/.claude/usage-cache.json"
quota_resets_at=""

# Only refresh cache occasionally (every 5 minutes)
cache_stale=1
if [ -f "$usage_cache" ]; then
  cache_age=$(($(date +%s) - $(stat -f %m "$usage_cache" 2>/dev/null || echo 0)))
  [ "$cache_age" -lt 300 ] && cache_stale=0
fi

# Fetch if stale (fast timeout)
USAGE_KEY="${TERMINAUT_USAGE_KEY:-}"
if [ -z "$USAGE_KEY" ] && [ -f "$HOME/.terminaut/config.json" ] && [ "$HAS_JQ" -eq 1 ]; then
  USAGE_KEY=$(jq -r '.usageKey // empty' "$HOME/.terminaut/config.json" 2>/dev/null)
fi

if [ "$cache_stale" -eq 1 ] && [ "$HAS_JQ" -eq 1 ] && [ -n "$USAGE_KEY" ]; then
  USAGE_WORKER_URL="https://claude-usage-proxy.peteknowsai.workers.dev?key=${USAGE_KEY}"
  fresh_data=$(curl -s --max-time 1 "$USAGE_WORKER_URL" 2>/dev/null)
  if echo "$fresh_data" | jq -e '.weekly' >/dev/null 2>&1; then
    echo "$fresh_data" > "$usage_cache"
  fi
fi

if [ -f "$usage_cache" ] && [ "$HAS_JQ" -eq 1 ]; then
  weekly_val=$(jq -r '.weekly // empty' "$usage_cache" 2>/dev/null)
  [ -n "$weekly_val" ] && [ "$weekly_val" != "null" ] && weekly_pct=$(printf "%.0f" "$weekly_val" 2>/dev/null)
  quota_resets_at=$(jq -r '.resetsAt // empty' "$usage_cache" 2>/dev/null)
fi

# ---- color functions ----
context_color() {
  if [ "$context_pct" -ge 80 ]; then
    [ "$use_color" -eq 1 ] && printf '\033[38;5;203m'
  elif [ "$context_pct" -ge 60 ]; then
    [ "$use_color" -eq 1 ] && printf '\033[38;5;215m'
  else
    [ "$use_color" -eq 1 ] && printf '\033[38;5;158m'
  fi
}

# ---- render terminal output (minimal) ----
# Output our statusline only - nothing else
printf "$(dir_color)📁 %s$(rst)  $(model_color)🤖 %s$(rst)" "$current_dir" "$model_name"
[ -n "$cc_version" ] && printf "  $(version_color)📟 v%s$(rst)" "$cc_version"
printf "\n"

# ---- Write state to Terminaut daemon ----
mkdir -p "$HOME/.terminaut/states"

if [ "$HAS_JQ" -eq 1 ]; then
  project_name=$(basename "$current_dir" | tr -cd '[:alnum:]-_')
  STATE_FILE="$HOME/.terminaut/states/project-${project_name}.json"

  # Preserve existing todos
  existing_todos="[]"
  [ -f "$STATE_FILE" ] && existing_todos=$(jq -c '.todos // []' "$STATE_FILE" 2>/dev/null || echo "[]")

  # Context window data
  total_input=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0' 2>/dev/null)
  total_output=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0' 2>/dev/null)
  context_size_from_input=$(echo "$input" | jq -r '.context_window.context_window_size // 200000' 2>/dev/null)
  used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // 0' 2>/dev/null)
  remaining_pct=$(echo "$input" | jq -r '.context_window.remaining_percentage // 100' 2>/dev/null)
  current_input=$(echo "$input" | jq -r '.context_window.current_usage.input_tokens // 0' 2>/dev/null)
  current_output=$(echo "$input" | jq -r '.context_window.current_usage.output_tokens // 0' 2>/dev/null)
  cache_creation=$(echo "$input" | jq -r '.context_window.current_usage.cache_creation_input_tokens // 0' 2>/dev/null)
  cache_read=$(echo "$input" | jq -r '.context_window.current_usage.cache_read_input_tokens // 0' 2>/dev/null)

  # Escape strings
  model_escaped=$(echo "$model_name" | sed 's/"/\\"/g')
  version_escaped=$(echo "$cc_version" | sed 's/"/\\"/g')
  dir_escaped=$(echo "$current_dir" | sed 's/"/\\"/g')

  # Extract todos from transcript (lightweight - just grep/jq)
  transcript_path=$(echo "$input" | jq -r '.transcript_path // ""' 2>/dev/null)
  session_todos="[]"
  if [ -n "$transcript_path" ] && [ -f "$transcript_path" ]; then
    session_todos=$(grep '"name":"TodoWrite"' "$transcript_path" 2>/dev/null | tail -1 | jq -c '.message.content[0].input.todos // []' 2>/dev/null)
  fi

  # Use session todos if available
  if [ -n "$session_todos" ] && [ "$session_todos" != "null" ] && [ "$session_todos" != "[]" ]; then
    todos_json="$session_todos"
  else
    todos_json="$existing_todos"
  fi
  [ -z "$todos_json" ] || [ "$todos_json" = "null" ] && todos_json="[]"

  # Extract used commands from transcript (lightweight)
  used_commands="[]"
  if [ -n "$transcript_path" ] && [ -f "$transcript_path" ]; then
    used_commands=$(grep -o '<command-name>[^<]*</command-name>' "$transcript_path" 2>/dev/null | \
      sed 's/<[^>]*>//g' | sed 's|^/||' | sort -u | \
      jq -R -s 'split("\n") | map(select(. != ""))' 2>/dev/null || echo "[]")
  fi
  [ -z "$used_commands" ] || [ "$used_commands" = "null" ] && used_commands="[]"

  # Escape transcript path for JSON
  transcript_escaped=$(echo "$transcript_path" | sed 's/"/\\"/g')

  # Write minimal state (daemon will enrich with git/PRs/skills)
  STATE_TMP="${STATE_FILE}.tmp.$$"
  cat > "$STATE_TMP" <<JSONEOF
{
  "projectName": "$project_name",
  "model": "$model_escaped",
  "version": "$version_escaped",
  "cwd": "$dir_escaped",
  "transcriptPath": "$transcript_escaped",
  "contextPercent": ${context_pct:-0},
  "quotaPercent": ${weekly_pct:-0},
  "quotaResetsAt": "${quota_resets_at:-}",
  "todos": $todos_json,
  "usedCommands": $used_commands,
  "context": {
    "totalInputTokens": ${total_input:-0},
    "totalOutputTokens": ${total_output:-0},
    "maxTokens": ${context_size_from_input:-200000},
    "usedPercent": ${used_pct:-0},
    "remainingPercent": ${remaining_pct:-100},
    "currentInput": ${current_input:-0},
    "currentOutput": ${current_output:-0},
    "cacheCreation": ${cache_creation:-0},
    "cacheRead": ${cache_read:-0}
  },
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
JSONEOF
  mv "$STATE_TMP" "$STATE_FILE"
fi
