#!/usr/bin/env bash
# ConfigChange: append a line to a local audit log whenever settings or skills
# change during a session. Runs async; it records, it does not block.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

command -v jq >/dev/null 2>&1 || exit 0
read_input

mkdir -p "$SCRATCH_DIR"
jq -c --arg at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  '{at: $at, session: .session_id, source: .source, file: .file_path}' \
  <<<"$HOOK_INPUT" >>"$SCRATCH_DIR/config-audit.jsonl"
