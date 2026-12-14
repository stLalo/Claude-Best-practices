#!/usr/bin/env bash
# PreToolUse (Read|Grep|Glob|Edit|Write|NotebookEdit): applies policy/path-policy.sh to the
# target path and, for writes, scans the new content for credentials.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

require_jq
read_input

tool="$(field '.tool_name')"
# Grep and Glob name their target in "path"; it is absent when they search the
# whole repository, where ignore rules keep secret files out of the results.
file="$(field '.tool_input.file_path // .tool_input.notebook_path // .tool_input.path')"
[[ -n "$file" ]] || exit 0

case "$tool" in
  Read|Grep|Glob) op=read ;;
  *) op=write ;;
esac

path="$(rel_path "$file")"
export CLAUDE_PROJECT_DIR="$PROJECT_DIR"

apply_policy "$POLICY_DIR/path-policy.sh" "$op" "$path"

if [[ "$op" == write ]]; then
  content="$(field '.tool_input.content // .tool_input.new_string // .tool_input.new_source')"
  if [[ -n "$content" ]]; then
    case "$path" in
      # The pattern list and its tests necessarily contain look-alikes.
      .claude/hooks/policy/secret-patterns.txt|scripts/agent-config/tests/*) ;;
      *) apply_policy "$POLICY_DIR/secret-scan.sh" <<<"$content" ;;
    esac
  fi
fi
