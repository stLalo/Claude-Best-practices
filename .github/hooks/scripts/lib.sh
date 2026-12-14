#!/usr/bin/env bash
# Shared helpers for the GitHub Copilot hook adapters.
#
# The rules themselves live in .claude/hooks/policy/ and are shared with the
# Claude Code adapters, so both tools enforce one policy. These adapters only
# translate Copilot's payload (toolName, toolArgs) into policy calls and the
# verdict back into Copilot's output format.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export CLAUDE_PROJECT_DIR="$ROOT"
# shellcheck source=../../../.claude/hooks/lib/common.sh
source "$ROOT/.claude/hooks/lib/common.sh"

copilot_decision() {
  log_decision "$1" "$2"
  jq -cn --arg d "$1" --arg r "$2" '{permissionDecision: $d, permissionDecisionReason: $r}'
}

# Guard hooks fail closed. Copilot also treats a non-zero exit as a denial,
# but an explicit reason tells the agent how to recover.
copilot_require_jq() {
  if ! command -v jq >/dev/null 2>&1; then
    printf '%s\n' '{"permissionDecision":"deny","permissionDecisionReason":"This repository needs jq to inspect tool calls. Install jq (it is part of copilot-setup-steps.yml), then retry."}'
    exit 0
  fi
}

# Reads the payload and normalises toolArgs, which arrives as an object on
# some surfaces and as a JSON-encoded string on others.
copilot_read_input() {
  HOOK_INPUT="$(cat)"
  TOOL_NAME="$(jq -r '.toolName // empty' <<<"$HOOK_INPUT")"
  TOOL_ARGS="$(jq -c '.toolArgs | if type == "string" then (fromjson? // {}) else (. // {}) end' <<<"$HOOK_INPUT" 2>/dev/null)"
  [[ -n "$TOOL_ARGS" ]] || TOOL_ARGS='{}'
  SESSION_ID="$(jq -r '.sessionId // .session_id // empty' <<<"$HOOK_INPUT")"
}

arg() {
  jq -r "$1 // empty" <<<"$TOOL_ARGS"
}

# The file a tool call targets, relative to the repository root.
target_path() {
  local path
  path="$(arg '.path // .file_path // .filePath // .filename')"
  [[ -n "$path" ]] || return 0
  rel_path "$path"
}

# apply_copilot_policy <policy script> [args...]: returns silently on allow;
# emits a decision and exits on deny, ask, a crash or an unrecognised verdict.
apply_copilot_policy() {
  local output verdict reason
  if ! output="$("$@")"; then
    copilot_decision deny "Policy script failed: $1"
    exit 0
  fi
  verdict="$(head -n 1 <<<"$output")"
  reason="$(tail -n +2 <<<"$output")"
  case "$verdict" in
    allow) ;;
    deny | ask)
      copilot_decision "$verdict" "$reason"
      exit 0
      ;;
    *)
      copilot_decision deny "Policy script gave no verdict: $1"
      exit 0
      ;;
  esac
}
