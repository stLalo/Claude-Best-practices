#!/usr/bin/env bash
# postToolUse: after a file is created or edited, regenerate mirrored agent
# configuration, format and lint the file, and check new comments against the
# comment standard. Findings go back to the agent as context.
#
# On surfaces that also run the Claude Code hooks this work happens twice;
# every step is idempotent, so the second pass is a no-op.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

command -v jq >/dev/null 2>&1 || exit 0
copilot_read_input

case "$TOOL_NAME" in
  create | edit | write | str_replace | insert | apply_patch) ;;
  *) exit 0 ;;
esac

path="$(target_path)"
[[ -n "$path" && "$path" != /* ]] || exit 0
cd "$ROOT" || exit 0
[[ -f "$path" ]] || exit 0

findings=()

case "$path" in
  .claude/rules/*.md | .claude/agents/*.md)
    if ! sync_out="$(python3 scripts/agent-config/sync.py 2>&1)"; then
      findings+=("Regenerating Copilot files from $path failed:"$'\n'"$sync_out")
    fi
    ;;
esac

scripts/dev/run.sh format-file "$path" >/dev/null 2>&1 || true

if ! lint_out="$(scripts/dev/run.sh lint-file "$path" 2>&1)"; then
  findings+=("Lint errors in $path (fix before continuing):"$'\n'"$(tail -n 40 <<<"$lint_out")")
fi

new_text="$(arg '.file_text // .content // .new_str // .new_string // .newString')"
if [[ -n "$new_text" ]]; then
  while IFS='|' read -r level message; do
    [[ -n "$level" ]] || continue
    if [[ "$level" == block ]]; then
      findings+=("$path: $message (must be fixed)")
    else
      findings+=("$path: $message")
    fi
  done < <("$POLICY_DIR/comment-policy.sh" "$path" <<<"$new_text")
fi

if ((${#findings[@]} > 0)); then
  joined="$(printf '%s\n' "${findings[@]}")"
  jq -cn --arg c "$joined" '{additionalContext: $c}'
fi

exit 0
