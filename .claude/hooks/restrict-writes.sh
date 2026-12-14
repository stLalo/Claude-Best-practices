#!/usr/bin/env bash
# PreToolUse (Edit|Write) for subagents with a narrow remit.
#
# Usage in subagent frontmatter:
#   command: '"${CLAUDE_PROJECT_DIR}"/.claude/hooks/restrict-writes.sh docs/ README.md'
#
# Each argument is a path prefix (ending in /) or an exact file, relative to the
# repository root. Writes anywhere else are denied. Tool restrictions decide
# which tools a subagent has; this decides where it may use them.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

require_jq
read_input

file="$(field '.tool_input.file_path // .tool_input.notebook_path')"
[[ -n "$file" ]] || exit 0
path="$(rel_path "$file")"

# "docs/../src/app.py" starts with "docs/" and is not under it.
case "/$path/" in
  */../* | */./* | *//*)
    pretool_decision deny "Write to a plain path without '..', './' or '//' segments; '$path' cannot be checked against this agent's remit."
    exit 0
    ;;
esac

for allowed in "$@"; do
  case "$allowed" in
    */) [[ "$path" == "$allowed"* ]] && exit 0 ;;
    *) [[ "$path" == "$allowed" ]] && exit 0 ;;
  esac
done

pretool_decision deny "This agent may only write under: $*. '$path' is outside its remit; report the needed change to the coordinator instead of making it."
