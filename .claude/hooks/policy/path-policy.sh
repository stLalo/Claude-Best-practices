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

# Collapse "//", "/./" and "dir/.." so that a rule cannot be dodged by
# spelling the same file differently. Leading ".." segments are kept: they
# mean the path leaves the repository.
canonical() {
  local raw="$1" part result=() lead="" old_ifs="$IFS"
  [[ "$raw" == /* ]] && lead="/"
  IFS=/
  # shellcheck disable=SC2086  # Splitting on "/" is the point.
  set -f; set -- $raw; set +f
  IFS="$old_ifs"
  for part in "$@"; do
    case "$part" in
      "" | .) ;;
      ..)
        if ((${#result[@]} > 0)) && [[ "${result[${#result[@]} - 1]}" != .. ]]; then
          unset "result[${#result[@]}-1]"
        elif [[ -z "$lead" ]]; then
          result+=(..)
        fi
        ;;
      *) result+=("$part") ;;
    esac
  done
  local joined=""
  for part in ${result[@]+"${result[@]}"}; do joined+="${joined:+/}$part"; done
  printf '%s' "$lead$joined"
}

path="$(canonical "$path")"
# An absolute path that points back into the repository is a repository path.
case "$path" in
  "$project_dir"/*) path="${path#"$project_dir"/}" ;;
esac
base="${path##*/}"
# Names are compared in lower case: on macOS and Windows .ENV is .env.
lower_path="$(tr '[:upper:]' '[:lower:]' <<<"$path")"
lower_base="${lower_path##*/}"

# --- secrets: no reads, no writes ------------------------------------------------
case "$lower_base" in
  .env.example|.env.sample|.env.template|.env.dist) ;;
  .env|.env.*|.envrc)
    verdict deny "'$path' holds secrets. Agents work from .env.example (names and safe defaults); a human provisions real values." ;;
esac
case "$lower_base" in
  *.pem|*.key|*.p12|*.pfx|*.jks|*.keystore|id_rsa*|id_dsa*|id_ecdsa*|id_ed25519*|*.tfstate|*.tfstate.*|*.tfvars|credentials*.json|service-account*.json|secrets.yml|secrets.yaml|secrets.json|.netrc|.pgpass|.pypirc|.git-credentials)
    verdict deny "'$path' is key or credential material and is off limits to agents." ;;
esac
case "/$lower_path" in
  */secrets/*|*/.aws/*|*/.ssh/*|*/.gnupg/*|*/.kube/*|*/.docker/config.json)
    verdict deny "'$path' is in a secrets directory and is off limits to agents." ;;
  */.git/config|*/.git/credentials)
    verdict deny "'$path' can hold access tokens. Use 'git config --get <name>' or 'git remote -v' for the value you need." ;;
esac

[[ "$op" == write ]] || { echo allow; exit 0; }

# --- writes outside the repository ----------------------------------------------
case "$path" in
  /*|..|../*)
    verdict ask "'$path' is outside the repository. Confirm that an agent should write there." ;;
esac

# --- never hand-edited ------------------------------------------------------------
case "/$lower_path" in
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
# Hooks run the Makefile and the scripts behind it with the user's own
# permissions, and an agent definition can declare hooks and tools, so those
# are guardrails too. The shell rule in command-policy.sh uses the same list.
case "$lower_path" in
  .claude/settings.json|.claude/settings.local.json|.claude/hooks/*|.claude/agents/*|.github/hooks/*|.github/workflows/*|.github/codeowners|codeowners|.mcp.json|.vscode/mcp.json|scripts/agent-config/*|scripts/dev/*|makefile)
    verdict ask "'$path' is agent governance (hooks, permissions, agent definitions, CI, code owners, MCP servers, or the commands the hooks run). Changes to the guardrails need human approval; explain what changes and why." ;;
esac

echo allow
