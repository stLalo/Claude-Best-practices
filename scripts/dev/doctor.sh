#!/usr/bin/env bash
# Checks the prerequisites of the agent tooling itself (not of the application
# stack, which scripts/dev/run.sh setup handles). Exits non-zero if a required
# tool is missing so `make setup` fails early with an actionable message.

set -uo pipefail

missing=0

require() {
  local tool="$1" why="$2"
  if command -v "$tool" >/dev/null 2>&1; then
    printf '  ok       %-10s\n' "$tool"
  else
    printf '  MISSING  %-10s %s\n' "$tool" "$why"
    missing=1
  fi
}

recommend() {
  local tool="$1" why="$2"
  if command -v "$tool" >/dev/null 2>&1; then
    printf '  ok       %-10s\n' "$tool"
  else
    printf '  optional %-10s %s\n' "$tool" "$why"
  fi
}

echo "Required:"
require git "version control"
require bash "hook and contract scripts"
require jq "hooks parse their JSON input with jq; without it the guard hooks fail closed"
require python3 "agent-config and docs validators (standard library only)"
require make "the command contract"

echo "Recommended:"
recommend gh "pull request and issue skills"
recommend shellcheck "lints hook scripts"
recommend gitleaks "deeper secret scanning in make security-scan"

if [[ "$missing" -ne 0 ]]; then
  echo
  echo "Install the missing required tools, then run 'make setup' again." >&2
  exit 1
fi
