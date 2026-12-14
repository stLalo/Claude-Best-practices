#!/usr/bin/env bash
# PostToolUse (Edit|Write): keeps every edit clean without spending the agent's
# attention on it.
#   1. Regenerates Copilot files when one of their sources of truth changed.
#   2. Formats the edited file.
#   3. Lints the edited file and checks new comments against the comment rules.
# Lint errors and placeholder comments block (the agent must fix them now);
# style findings are passed back as context.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

command -v jq >/dev/null 2>&1 || exit 0
read_input

file="$(field '.tool_input.file_path')"
[[ -n "$file" && -f "$file" ]] || exit 0
path="$(rel_path "$file")"
# Files outside the repository are not ours to format.
[[ "$path" != /* ]] || exit 0

cd "$PROJECT_DIR" || exit 0

blocking=()
advisory=()

# AGENT_HOOKS_RUN_PROJECT_CODE=off: an agent job in CI holds secrets, and these
# scripts may come from a branch nobody has reviewed. The comment check below
# is part of the hook itself and still runs.
if [[ "${AGENT_HOOKS_RUN_PROJECT_CODE:-on}" != off ]]; then
  case "$path" in
    .claude/rules/*.md|.claude/agents/*.md)
      if ! sync_out="$(python3 scripts/agent-config/sync.py 2>&1)"; then
        blocking+=("Regenerating Copilot files from $path failed:"$'\n'"$sync_out")
      fi ;;
  esac

  scripts/dev/run.sh format-file "$file" >/dev/null 2>&1 || true

  if ! lint_out="$(scripts/dev/run.sh lint-file "$file" 2>&1)"; then
    blocking+=("Lint errors in $path:"$'\n'"$(tail -n 40 <<<"$lint_out")")
  fi
fi

new_text="$(field '.tool_input.content // .tool_input.new_string')"
if [[ -n "$new_text" ]]; then
  while IFS='|' read -r level message; do
    [[ -n "$level" ]] || continue
    if [[ "$level" == block ]]; then blocking+=("$path: $message"); else advisory+=("$path: $message"); fi
  done < <("$POLICY_DIR/comment-policy.sh" "$path" <<<"$new_text")
fi

join_lines() { local IFS=$'\n'; printf '%s' "$*"; }

if (( ${#blocking[@]} > 0 )); then
  log_decision block "post-edit: ${blocking[0]%%$'\n'*}"
  # bash 3.2 (stock macOS) treats an empty array as unset under `set -u`.
  jq -n --arg r "$(join_lines "${blocking[@]}" ${advisory[@]+"${advisory[@]}"})" '{decision: "block", reason: $r}'
elif (( ${#advisory[@]} > 0 )); then
  jq -n --arg c "$(join_lines "${advisory[@]}")" \
    '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $c}}'
fi
