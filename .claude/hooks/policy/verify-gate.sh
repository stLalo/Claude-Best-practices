#!/usr/bin/env bash
# The definition-of-done gate, shared by every agent's "about to stop" hook.
#
# Usage:  verify-gate.sh <session-id>
# Output: first line is the verdict; following lines are details for the agent.
#   pass      nothing changed since the last passing run, or `make verify-fast` passed
#   fail      verification failed; the agent must keep working
#   give-up   still failing after MAX_ATTEMPTS consecutive blocks; let the agent
#             stop so a human sees the failure instead of an endless loop
# Always exits 0.
#
# Environment:
#   AGENT_STOP_GATE=off        disable the gate (for humans exploring; not for CI)
#   AGENT_STOP_GATE_ATTEMPTS   consecutive blocks before giving up (default 3)
#   AGENT_HOOKS_RUN_PROJECT_CODE=off
#                              never run the project's own commands from a hook.
#                              For agent jobs in CI that hold secrets, where the
#                              Makefile may come from an unreviewed branch.
#
# State lives in .claude/scratch/gate/, which the agent can write. It is read
# as data only (compared as text, or parsed as a number), never evaluated.

set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

session="${1:-default}"
session="${session//[^A-Za-z0-9_-]/_}"
max_attempts="${AGENT_STOP_GATE_ATTEMPTS:-3}"
dedupe_seconds="${AGENT_STOP_GATE_DEDUPE_SECONDS:-15}"
[[ "$max_attempts" =~ ^[0-9]+$ ]] || max_attempts=3
[[ "$dedupe_seconds" =~ ^[0-9]+$ ]] || dedupe_seconds=15

if [[ "${AGENT_STOP_GATE:-on}" == off ]]; then
  log_decision bypass "AGENT_STOP_GATE=off: stop gate skipped for session $session"
  echo pass
  exit 0
fi

if [[ "${AGENT_HOOKS_RUN_PROJECT_CODE:-on}" == off ]]; then
  echo pass
  exit 0
fi

mkdir -p "$SCRATCH_DIR/gate"
state="$SCRATCH_DIR/gate/$session"
log="$state.log"

fingerprint="$(tree_fingerprint)"

if [[ -f "$state.pass" && "$(cat "$state.pass")" == "$fingerprint" ]]; then
  echo pass
  exit 0
fi

# The gate already gave up on exactly this tree. Blocking again would restart
# the loop it was meant to end, so repeat the message and let the turn finish.
if [[ -f "$state.gaveup" && "$(cat "$state.gaveup")" == "$fingerprint" ]]; then
  echo give-up
  echo "make verify-fast is still failing and nothing has changed since the gate gave up. A human needs to look. Full log: ${log#"$PROJECT_DIR"/}"
  exit 0
fi

# Two tools may run this gate for the same stop (Copilot reads Claude hooks
# too). Reuse a result computed seconds ago for the same tree rather than
# running the suite twice and double-counting the attempt. The window is
# short on purpose: a later stop on an unchanged tree is a new attempt.
if [[ -f "$state.fail" && "$(cat "$state.fail")" == "$fingerprint" ]]; then
  age=$(( $(date +%s) - $(stat -c %Y "$state.fail" 2>/dev/null || stat -f %m "$state.fail" 2>/dev/null || echo 0) ))
  if (( age < dedupe_seconds )); then
    echo fail
    echo "make verify-fast is failing (result reused from ${age}s ago; the tree has not changed)."
    tail -n 60 "$log" 2>/dev/null
    exit 0
  fi
fi

cd "$PROJECT_DIR" || { echo pass; exit 0; }

# GNU timeout is "gtimeout" on macOS with coreutils. Without either, the limit
# is the hook's own timeout in the agent's settings.
runner=(make verify-fast)
for limiter in timeout gtimeout; do
  if command -v "$limiter" >/dev/null 2>&1; then
    runner=("$limiter" 600 make verify-fast)
    break
  fi
done

if "${runner[@]}" >"$log" 2>&1; then
  # Formatters may have touched files; fingerprint the tree as it is now.
  tree_fingerprint >"$state.pass"
  rm -f "$state.fail" "$state.attempts" "$state.gaveup"
  echo pass
  exit 0
fi

# Arithmetic expansion evaluates what it is given, so the counter is checked
# to be a plain number before it gets near one.
attempts="$(cat "$state.attempts" 2>/dev/null || true)"
[[ "$attempts" =~ ^[0-9]+$ ]] || attempts=0
attempts=$((attempts + 1))
# The run may have written reports or caches; fingerprint the tree as it is
# now, or the next stop on an untouched tree would look like a new one.
fingerprint="$(tree_fingerprint)"
echo "$fingerprint" >"$state.fail"

if (( attempts >= max_attempts )); then
  rm -f "$state.attempts"
  echo "$fingerprint" >"$state.gaveup"
  log_decision give-up "stop gate gave up after $attempts failed attempts in session $session"
  echo give-up
  echo "make verify-fast is still failing after $attempts attempts. Stopping so a human can look. Full log: ${log#"$PROJECT_DIR"/}"
  exit 0
fi

echo "$attempts" >"$state.attempts"
log_decision block "stop gate: make verify-fast failed (attempt $attempts of $max_attempts) in session $session"
echo fail
echo "make verify-fast failed (attempt $attempts of $max_attempts). The work is not done until it passes."
echo "Fix the cause; do not weaken, skip or delete a check to get green. If a failure is unrelated to your change, stop and report it with the evidence."
echo "--- last lines of the log (${log#"$PROJECT_DIR"/}) ---"
tail -n 60 "$log"
