#!/usr/bin/env bash
# sessionStart: record the stop-gate baseline and tell the agent where it is.
#
# Dependencies are installed by .github/workflows/copilot-setup-steps.yml for
# the cloud agent, so this hook stays fast and only reports state.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

command -v jq >/dev/null 2>&1 || exit 0
copilot_read_input
cd "$ROOT" || exit 0

session="${SESSION_ID:-copilot}"
session="${session//[^A-Za-z0-9_-]/_}"

# A session that changes nothing is never held by the stop gate.
mkdir -p "$SCRATCH_DIR/gate"
if [[ ! -f "$SCRATCH_DIR/gate/$session.pass" ]]; then
  tree_fingerprint >"$SCRATCH_DIR/gate/$session.pass"
fi

notes=()
branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
dirty="$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
notes+=("Git: branch '$branch', $dirty uncommitted path(s).")

shopt -s nullglob
plans=()
for plan in docs/plans/active/*.md; do
  [[ "$(basename "$plan")" == README.md ]] || plans+=("$plan")
done
shopt -u nullglob
if ((${#plans[@]} > 0)); then
  notes+=("Active execution plan(s): ${plans[*]}. Each records its own progress and decisions.")
fi

notes+=("Repository commands run through make: setup, lint, test, test-functional, verify. AGENTS.md is the map to the rest.")

jq -cn --arg c "$(printf '%s\n' "${notes[@]}")" '{additionalContext: $c}'
