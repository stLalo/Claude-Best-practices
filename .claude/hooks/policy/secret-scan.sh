#!/usr/bin/env bash
# Reads text on stdin and reports whether it contains a credential.
# Output: "allow", or "deny" followed by a reason. Always exits 0.

set -uo pipefail

POLICY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if grep -qE -f <(grep -vE '^(#|$)' "$POLICY_DIR/secret-patterns.txt") -; then
  echo deny
  echo "The content matches a credential pattern (see .claude/hooks/policy/secret-patterns.txt). Secrets never go in files or prompts: read them from the environment, and rotate the credential if it was real."
else
  echo allow
fi
