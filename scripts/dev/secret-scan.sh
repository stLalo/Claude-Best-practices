#!/usr/bin/env bash
# Scans tracked files for committed secrets. Uses gitleaks when installed and
# falls back to the same high-signal patterns the pre-edit hook enforces, so a
# machine without gitleaks still gets a meaningful check.

set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

if command -v gitleaks >/dev/null 2>&1; then
  exec gitleaks detect --no-banner --redact --source .
fi

echo "gitleaks not installed; using built-in patterns from .claude/hooks/policy/secret-patterns.txt" >&2

patterns=".claude/hooks/policy/secret-patterns.txt"
found=0
while IFS= read -r file; do
  # The pattern file itself and test fixtures legitimately contain look-alikes.
  case "$file" in
    "$patterns"|*/fixtures/*|*.lock|*-lock.json|*-lock.yaml) continue ;;
  esac
  if matches="$(grep -nEI -f <(grep -vE '^(#|$)' "$patterns") -- "$file" 2>/dev/null)"; then
    printf '%s\n' "$matches" | sed -E "s|^([0-9]+):.*|$file:\1: possible secret|"
    found=1
  fi
done < <(git ls-files)

if [[ "$found" -ne 0 ]]; then
  echo "Possible secrets found. Remove them, rotate the credential, and load it from the environment." >&2
  exit 1
fi
echo "No secrets found."
