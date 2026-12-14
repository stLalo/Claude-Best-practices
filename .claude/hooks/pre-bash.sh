#!/usr/bin/env bash
# PreToolUse (Bash): applies policy/command-policy.sh to the command about to run.
# Emits a deny or ask decision; stays silent to let the normal permission flow continue.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

require_jq
read_input

command="$(field '.tool_input.command')"
[[ -n "$command" ]] || exit 0

cd "$PROJECT_DIR" || exit 0
apply_policy "$POLICY_DIR/command-policy.sh" "$command"
