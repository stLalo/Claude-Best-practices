#!/usr/bin/env bash
# Decides whether a file may be read or written by an agent.
#
# Usage:  path-policy.sh <read|write> <path relative to the project root>
# Output: first line is the verdict (allow | ask | deny); following lines are
#         the reason, written for the agent. Always exits 0.

set -uo pipefail

op="${1:-}"
path="${2:-}"
project_dir="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"

verdict() {
  echo "$1"
  echo "$2"
  exit 0
}

path="${path#./}"
base="${path##*/}"

# --- secrets: no reads, no writes ------------------------------------------------
case "$base" in
  .env.example|.env.sample|.env.template|.env.dist) ;;
  .env|.env.*)
    verdict deny "'$path' holds secrets. Agents work from .env.example (names and safe defaults); a human provisions real values." ;;
esac
case "$base" in
  *.pem|*.key|*.p12|*.pfx|*.jks|*.keystore|id_rsa*|id_dsa*|id_ecdsa*|id_ed25519*|*.tfstate|*.tfstate.*|credentials.json|service-account*.json|.netrc|.pgpass)
    verdict deny "'$path' is key or credential material and is off limits to agents." ;;
esac
case "/$path" in
  */secrets/*|*/.aws/*|*/.ssh/*|*/.gnupg/*)
    verdict deny "'$path' is in a secrets directory and is off limits to agents." ;;
esac

[[ "$op" == write ]] || { echo allow; exit 0; }

# --- writes outside the repository ----------------------------------------------
case "$path" in
  /*|..|../*|*/../*)
    verdict ask "'$path' is outside the repository. Confirm that an agent should write there." ;;
esac

# --- never hand-edited ------------------------------------------------------------
case "/$path" in
  */.git/*)
    verdict deny "Do not edit .git internals. Use git commands." ;;
  */node_modules/*|*/.venv/*|*/venv/*|*/__pycache__/*)
    verdict deny "'$path' is installed or generated output. Change the source or the dependency manifest and rebuild." ;;
esac
# Build output directories are only recognised at the repository root, where the
# name is unambiguous (src/build/ may be real source).
case "$path" in
  dist/*|build/*|target/*|vendor/*|out/*|coverage/*)
    verdict deny "'$path' is installed or generated output. Change the source or the dependency manifest and rebuild." ;;
esac
case "$base" in
  package-lock.json|pnpm-lock.yaml|yarn.lock|bun.lock|bun.lockb|uv.lock|poetry.lock|Pipfile.lock|Cargo.lock|go.sum|Gemfile.lock|composer.lock)
    verdict deny "Lockfiles are written by the package manager, never by hand. Change the manifest and run the package manager so the lockfile stays consistent." ;;
esac

# Files generated from a source of truth carry a marker in their first lines.
if [[ -f "$project_dir/$path" ]]; then
  marker="$(head -n 12 "$project_dir/$path" 2>/dev/null | grep -m1 -oE 'GENERATED from [^ ]+' || true)"
  if [[ -n "$marker" ]]; then
    verdict deny "'$path' is ${marker}. Edit that source file, then run 'make sync-agent-config' to regenerate this one."
  fi
fi

# --- governance: a human approves changes to the guardrails -----------------------
case "$path" in
  .claude/settings.json|.claude/settings.local.json|.claude/hooks/*|.github/hooks/*|.github/workflows/*|.github/CODEOWNERS|CODEOWNERS|.mcp.json|.vscode/mcp.json|scripts/agent-config/*)
    verdict ask "'$path' is agent governance (hooks, permissions, CI, code owners or MCP servers). Changes to the guardrails need human approval; explain what changes and why." ;;
esac

echo allow
