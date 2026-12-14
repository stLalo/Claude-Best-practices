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
  pass) ;;
  fail) jq -n --arg r "$details" '{decision: "block", reason: $r}' ;;
  give-up) jq -n --arg m "$details" '{systemMessage: $m}' ;;
  *)
    # The gate itself broke. Say so once; blocking again while Claude is
    # already continuing because of this hook would loop without end.
    message="The stop gate did not return a verdict, so the definition of done is unverified. Run 'make verify-fast' and 'make agent-config-check', and report the result."
    log_decision error "stop gate: no verdict from verify-gate.sh"
    if [[ "$(field '.stop_hook_active')" == true ]]; then
      jq -n --arg m "$message" '{systemMessage: $m}'
    else
      jq -n --arg r "$message" '{decision: "block", reason: $r}'
    fi ;;
esac
