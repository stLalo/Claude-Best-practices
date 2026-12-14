#!/usr/bin/env bash
# UserPromptSubmit: stop a pasted credential before it enters the conversation
# (and from there the transcript on disk).

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

command -v jq >/dev/null 2>&1 || exit 0
read_input

prompt="$(field '.prompt')"
[[ -n "$prompt" ]] || exit 0

verdict="$("$POLICY_DIR/secret-scan.sh" <<<"$prompt" | head -n 1)"
if [[ "$verdict" == deny ]]; then
  log_decision block "prompt contained a credential"
  jq -n '{decision: "block", reason: "The prompt looks like it contains a credential, so it was not sent. Remove the secret (refer to it by environment variable name instead) and rotate it if it was real."}'
fi
