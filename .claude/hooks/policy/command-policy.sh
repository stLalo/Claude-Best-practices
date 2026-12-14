#!/usr/bin/env bash
# Decides whether a shell command may run.
#
# Usage:  command-policy.sh "<command line>"
# Output: first line is the verdict (allow | ask | deny); following lines are
#         the reason, written for the agent so it knows what to do instead.
# Always exits 0. The caller (a Claude Code or Copilot hook adapter) translates
# the verdict into its own protocol.
#
# This is pattern matching on a string, so it is a guardrail against mistakes,
# not a security boundary: a determined command can be rewritten to slip past.
# The sandbox and the credentials an agent holds are the boundary. See
# docs/security/agent-security.md.

set -uo pipefail

cmd="${1:-}"
# Collapse whitespace so patterns need not care about spacing or newlines.
cmd="$(tr '\n\t' '  ' <<<"$cmd" | tr -s ' ')"

verdict() {
  echo "$1"
  echo "$2"
  exit 0
}

matches() { [[ "$cmd" =~ $1 ]]; }

# A command boundary: start of line, or after ; & | ( or whitespace.
B='(^|[;&|(]|[[:space:]])'

# --- deny: never correct for an agent -------------------------------------------

# Recursive force-delete of the filesystem root, home, or the whole working tree.
rm_rf="${B}rm[[:space:]]+(-[a-zA-Z]*[rR][a-zA-Z]*f[a-zA-Z]*|-[a-zA-Z]*f[a-zA-Z]*[rR][a-zA-Z]*|-[rR][[:space:]]+-f|-f[[:space:]]+-[rR]|--recursive[[:space:]]+--force|--force[[:space:]]+--recursive)[[:space:]]+(--[[:space:]]+)?"
if matches "${rm_rf}(/|/\*|~|~/|\\\$HOME|\\\$HOME/|\.|\./|\.\.|\.\./|\*|\.git|\.git/)([[:space:]]|[;&|)]|\$)"; then
  verdict deny "Refusing a recursive force-delete of the root, home or working directory. Delete the specific build output or directory you mean, by name."
fi

if matches "${B}git[[:space:]]+(-[^[:space:]]+[[:space:]]+)*(commit|push|merge|rebase|am)[[:space:]].*--no-verify"; then
  verdict deny "--no-verify skips the repository's checks. Run the checks, read the failure and fix it; if a check is wrong, say so and stop."
fi

if matches "${B}git[[:space:]]+(-[^[:space:]]+[[:space:]]+)*push([[:space:]]|\$)"; then
  if matches "--force-with-lease"; then
    verdict ask "Force-pushing (with lease) rewrites published history on the remote branch. Confirm that the branch is yours and nobody else has built on it."
  fi
  if matches "[[:space:]](--force|-f|-[a-zA-Z]*f[a-zA-Z]*)([[:space:]]|\$)" || matches "[[:space:]]\+[^[:space:]]+"; then
    verdict deny "Force-pushing can destroy other people's commits. Merge or rebase onto the remote branch and push normally."
  fi
  if matches "[[:space:]](origin[[:space:]]+)?(HEAD:)?(refs/heads/)?(main|master|trunk|production|release)([[:space:]]|\$)"; then
    verdict deny "Direct pushes to a protected branch are not allowed. Push your feature branch and open a pull request."
  fi
  # POLICY_CURRENT_BRANCH lets the tests pin the branch; agents cannot use it
  # to dodge the rule because hooks run in the harness's environment.
  current_branch="${POLICY_CURRENT_BRANCH:-$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)}"
  case "$current_branch" in
    main|master|trunk|production|release)
      if ! matches "push[[:space:]]+[^[:space:]-][^[:space:]]*[[:space:]]+[^[:space:]]+"; then
        verdict deny "You are on '$current_branch'. Create a feature branch (git switch -c <type>/<short-topic>), then push that and open a pull request."
      fi ;;
  esac
fi

if matches "${B}(curl|wget)[[:space:]][^|;&]*\|[[:space:]]*(sudo[[:space:]]+)?(ba|z|da|k)?sh([[:space:]]|\$)"; then
  verdict deny "Piping a download into a shell runs unreviewed code. Download the script, read it, pin its checksum, then run it."
fi

if matches "${B}chmod[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*(0?777|a\+rwx)([[:space:]]|\$)"; then
  verdict deny "World-writable permissions are never the fix. Grant the narrowest permission that works (for a script: chmod +x)."
fi

# Reading secret files through the shell (the Read tool is covered by path-policy.sh).
if matches "${B}(cat|less|more|head|tail|bat|nl|xxd|od|strings|base64|grep|rg|awk|sed|source|\.)[[:space:]]+([^;&|]*[[:space:]/])?\.env(\.[A-Za-z0-9_-]+)?([[:space:]]|[;&|]|\$)" \
   && ! matches "\.env\.(example|sample|template|dist)([[:space:]]|[;&|]|\$)"; then
  verdict deny "Environment files hold secrets and must not enter the conversation. Read variable names from .env.example; the values stay on the machine."
fi

# Writing protected files through the shell, which would sidestep the edit hook.
write_ops="(>>?|tee[[:space:]]+(-a[[:space:]]+)?|sed[[:space:]]+(-[a-zA-Z]*i[^[:space:]]*)[[:space:]][^;&|]*|(cp|mv|install|ln)[[:space:]][^;&|]*|truncate[[:space:]][^;&|]*)"
remove_ops="(${B}rm[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*)"
if matches "${write_ops}[[:space:]]*[^;&|[:space:]]*(^|[[:space:]/'\"])(\.env(\.[A-Za-z0-9_-]+)?|\.git/[^[:space:]]*)([[:space:]'\"]|[;&|]|\$)" \
   && ! matches "\.env\.(example|sample|template|dist)"; then
  verdict deny "Shell writes to .env files or the .git directory are blocked. Use git commands for repository state; secrets are provisioned by a human."
fi
if matches "(${write_ops}|${remove_ops})[[:space:]]*[^;&|[:space:]]*(\.claude/settings[^[:space:]]*\.json|\.claude/hooks/|\.github/workflows/|\.github/hooks/|\.github/CODEOWNERS|\.mcp\.json)"; then
  verdict ask "This command changes agent governance files (hooks, settings, CI workflows, CODEOWNERS or MCP servers). A human must approve changes to the guardrails themselves."
fi

# --- ask: legitimate, but irreversible or outward-facing ------------------------

if matches "${B}git[[:space:]]+(-[^[:space:]]+[[:space:]]+)*(reset[[:space:]]+--hard|clean[[:space:]]+-[a-zA-Z]*f|checkout[[:space:]]+(--[[:space:]]+)?\.([[:space:]]|\$)|restore[[:space:]]+(--worktree[[:space:]]+)?\.([[:space:]]|\$)|stash[[:space:]]+(drop|clear)|branch[[:space:]]+-D|filter-branch|filter-repo)"; then
  verdict ask "This discards uncommitted work or rewrites history and cannot be undone. Confirm that nothing in the working tree needs to be kept."
fi

if matches "${B}sudo[[:space:]]"; then
  verdict ask "sudo changes the machine outside the repository. Confirm it is necessary, or find a project-local alternative."
fi

if matches "${B}(npm|pnpm|yarn|bun)[[:space:]]+publish|${B}cargo[[:space:]]+publish|${B}twine[[:space:]]+upload|${B}gem[[:space:]]+push|${B}docker[[:space:]]+push|${B}(terraform|tofu|pulumi)[[:space:]]+(apply|destroy|up)|${B}kubectl[[:space:]]+(apply|delete|replace|scale|rollout)|${B}helm[[:space:]]+(install|upgrade|uninstall|rollback)|${B}gh[[:space:]]+(release[[:space:]]+(create|delete)|pr[[:space:]]+merge|repo[[:space:]]+(delete|archive)|workflow[[:space:]]+run|secret[[:space:]]+set)|${B}(aws|gcloud|az)[[:space:]][^;&|]*[[:space:]](delete|destroy|terminate|remove|rm)([[:space:]-]|\$)"; then
  verdict ask "Publishing, deploying, merging or deleting remote resources affects systems outside this repository. A human approves these steps."
fi

shopt -s nocasematch
if matches "(drop[[:space:]]+(table|database|schema)|truncate[[:space:]]+table|delete[[:space:]]+from[[:space:]]+[a-z0-9_.\"\`]+[[:space:]]*(;|\"|'|\$))"; then
  verdict ask "This looks like a destructive database statement. Confirm the target is a disposable local or test database."
fi
shopt -u nocasematch

if matches "${B}(printenv|env)[[:space:]]*(\||>|\$)"; then
  verdict ask "Dumping the whole environment can put credentials into the conversation. Print only the variable you need."
fi

echo allow
