#!/usr/bin/env bash
# Shared helpers for the Claude Code hook adapters in this directory.
#
# Layering: adapters (this directory) translate a tool's hook payload into a
# call to a tool-agnostic policy script (policy/), then translate the verdict
# back. Copilot adapters in .github/hooks/ call the same policy scripts, so a
# rule is written once and enforced for every agent.

HOOKS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
POLICY_DIR="$HOOKS_DIR/policy"
PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$HOOKS_DIR/../.." && pwd)}"
SCRATCH_DIR="$PROJECT_DIR/.claude/scratch"

# Guard hooks fail closed: without jq the payload cannot be inspected, so the
# safe answer is to block and say how to fix it.
require_jq() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "Blocked: this repository's hooks need jq to inspect tool calls. Install jq, then run 'make doctor'." >&2
    exit 2
  fi
}

read_input() {
  HOOK_INPUT="$(cat)"
}

# field <jq-path>: prints the value, or nothing when absent.
field() {
  jq -r "$1 // empty" <<<"$HOOK_INPUT"
}

# Path relative to the project root; absolute paths outside it are returned unchanged.
rel_path() {
  local path="$1"
  case "$path" in
    "$PROJECT_DIR"/*) printf '%s' "${path#"$PROJECT_DIR"/}" ;;
    *) printf '%s' "$path" ;;
  esac
}

# log_decision <verdict> <reason>: appends one JSON line to the local decision
# log, so "which rules fire, and how often" can be answered from data. Logging
# never changes a verdict: every failure here is ignored.
log_decision() {
  mkdir -p "$SCRATCH_DIR" 2>/dev/null || return 0
  jq -cn --arg t "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg h "$(basename "$0")" \
    --arg v "$1" --arg r "$2" '{time: $t, hook: $h, verdict: $v, reason: $r}' \
    >>"$SCRATCH_DIR/hook-decisions.jsonl" 2>/dev/null || true
}

# pretool_decision <ask|deny> <reason>. "allow" is never emitted: staying
# silent leaves the normal permission flow in charge.
pretool_decision() {
  log_decision "$1" "$2"
  jq -n --arg d "$1" --arg r "$2" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: $d, permissionDecisionReason: $r}}'
}

# Runs a policy script and turns its "verdict<newline>reason" output into a
# PreToolUse decision. Returns on allow; emits the decision and exits the hook
# on anything else, including a policy that crashed or said nothing.
apply_policy() {
  local output verdict reason
  output="$("$@")" || { pretool_decision deny "Policy script failed: $1"; exit 0; }
  verdict="$(head -n 1 <<<"$output")"
  reason="$(tail -n +2 <<<"$output")"
  case "$verdict" in
    allow) ;;
    deny|ask)
      pretool_decision "$verdict" "$reason"
      exit 0 ;;
    # A guard that answers nothing recognisable has not said yes.
    *)
      pretool_decision deny "Policy script gave no verdict: $1. Run 'make agent-config-check' and fix the hook before continuing."
      exit 0 ;;
  esac
}

# A stable fingerprint of the working tree: HEAD, tracked changes and the
# content of untracked files. The stop gate uses it to skip work when nothing
# changed since the last passing run.
tree_fingerprint() {
  (
    cd "$PROJECT_DIR" || exit 0
    {
      git rev-parse HEAD 2>/dev/null
      git status --porcelain 2>/dev/null
      git diff HEAD 2>/dev/null
      git ls-files -o --exclude-standard -z 2>/dev/null | xargs -0 cat 2>/dev/null
    } | git hash-object --stdin
  )
}
