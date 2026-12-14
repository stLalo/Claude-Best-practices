#!/usr/bin/env bash
# Stop: the agent may not finish while `make verify-fast` fails.
# Deterministic enforcement of the definition of done; the logic lives in
# policy/verify-gate.sh so Copilot's agentStop hook enforces the same gate.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

command -v jq >/dev/null 2>&1 || exit 0
read_input

output="$("$POLICY_DIR/verify-gate.sh" "$(field '.session_id')")"
verdict="$(head -n 1 <<<"$output")"
details="$(tail -n +2 <<<"$output")"

case "$verdict" in
  fail) jq -n --arg r "$details" '{decision: "block", reason: $r}' ;;
  give-up) jq -n --arg m "$details" '{systemMessage: $m}' ;;
esac
