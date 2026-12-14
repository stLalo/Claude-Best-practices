#!/usr/bin/env bash
# SessionStart: orient the agent with facts it would otherwise spend tool calls
# discovering, and restore working state after a compaction or resume.
#
# Also records the working-tree fingerprint so the stop gate only verifies
# sessions that actually changed something.
#
# In Claude Code cloud sessions (CLAUDE_CODE_REMOTE=true) it installs
# dependencies first, because the VM starts from a fresh clone.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

if ! command -v jq >/dev/null 2>&1; then
  # Plain stdout is added to context on SessionStart.
  echo "jq is not installed. This repository's guard hooks block tool calls without it. Run 'make doctor' for the list of required tools."
  exit 0
fi
read_input

cd "$PROJECT_DIR" || exit 0
source_kind="$(field '.source')"
session="$(field '.session_id')"
session="${session//[^A-Za-z0-9_-]/_}"

notes=()

if [[ "${CLAUDE_CODE_REMOTE:-}" == "true" && "$source_kind" == "startup" ]]; then
  mkdir -p "$SCRATCH_DIR"
  if make setup >"$SCRATCH_DIR/setup.log" 2>&1; then
    notes+=("Dependencies were installed with 'make setup' (cloud session).")
  else
    notes+=("'make setup' failed in this cloud session; see .claude/scratch/setup.log before running tests.")
  fi
fi

# Baseline for the stop gate. Kept on resume and compaction so work already
# done in this session is still verified.
mkdir -p "$SCRATCH_DIR/gate"
if [[ -n "$session" && ! -f "$SCRATCH_DIR/gate/$session.pass" ]]; then
  tree_fingerprint >"$SCRATCH_DIR/gate/$session.pass"
fi

branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
dirty="$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
notes+=("Git: branch '$branch', $dirty uncommitted path(s).")
case "$branch" in
  main|master|trunk|production|release)
    notes+=("The current branch is protected. Work happens on a feature branch (<type>/<short-topic>) and reaches '$branch' through a pull request.") ;;
esac

shopt -s nullglob
plans=()
for plan in docs/plans/active/*.md; do
  [[ "$(basename "$plan")" == README.md ]] || plans+=("$plan")
done
shopt -u nullglob
if (( ${#plans[@]} > 0 )); then
  notes+=("Active execution plan(s): ${plans[*]}. Each records its own progress and decisions.")
fi

handoff="$SCRATCH_DIR/HANDOFF.md"
if [[ -f "$handoff" ]]; then
  notes+=("A handoff note from a previous session exists at .claude/scratch/HANDOFF.md:"$'\n'"$(head -c 4000 "$handoff")")
fi

case "$source_kind" in
  compact)
    notes+=("The conversation was just compacted. Exact values (paths, test names, error text, decisions) survive in the active plan and the handoff note, not in the summary; re-read them before continuing.") ;;
  resume)
    notes+=("This session was resumed. Files may have changed since the last turn; 'git status' and 'git log -5' show what is current.") ;;
esac

context="$(printf '%s\n' "${notes[@]}")"
jq -n --arg c "$context" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'
