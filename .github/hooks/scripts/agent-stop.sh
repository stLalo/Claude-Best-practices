#!/usr/bin/env bash
# agentStop: the agent may not finish while `make verify-fast` fails.
#
# The gate logic is shared with Claude Code's Stop hook
# (.claude/hooks/policy/verify-gate.sh). It skips sessions that changed
# nothing, reuses a recent result for an unchanged tree (so running both
# tools' hooks does not run the suite twice), and gives up with a visible
# message after repeated failures instead of looping.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

command -v jq >/dev/null 2>&1 || exit 0
copilot_read_input

output="$("$POLICY_DIR/verify-gate.sh" "${SESSION_ID:-copilot}")"
verdict="$(head -n 1 <<<"$output")"
details="$(tail -n +2 <<<"$output")"

case "$verdict" in
  fail) jq -cn --arg r "$details" '{decision: "block", reason: $r}' ;;
  give-up) printf '%s\n' "$details" >&2 ;;
esac

exit 0
