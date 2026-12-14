#!/usr/bin/env bash
# Decides whether a shell command may run.
#
# Usage:  command-policy.sh "<command line>"
# Output: first line is the verdict (allow | ask | deny); following lines are
#         the reason, written for the agent so it knows what to do instead.
# Always exits 0. The caller (a Claude Code or Copilot hook adapter) translates
# the verdict into its own protocol. A deny wins over an ask, wherever each
# appears in the command line.
#
# This is pattern matching on a string, so it is a guardrail against mistakes,
# not a security boundary: a determined command can be rewritten to slip past.
# The sandbox and the credentials an agent holds are the boundary. See
# docs/security/agent-security.md.
#
# Environment:
#   POLICY_CURRENT_BRANCH   overrides the checked-out branch (used by the tests)

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../lib/shell-text.sh"

raw="${1:-}"

# Matching cost grows faster than the input, and hooks run under a timeout
# that some tools treat as "allow". Refuse to judge what cannot be judged in time.
if ((${#raw} > 20000)); then
  echo ask
  echo "This command is too long for the command policy to inspect (over 20,000 characters). Write the script or data to a file with the edit tool, then run it."
  exit 0
fi

# One line, single-spaced, padded with a space at each end. Line breaks become
# command separators, so every pattern can anchor on whitespace or ";".
normalise() {
  local text="$1"
  text="${text//$'\\\n'/ }"
  text="${text//$'\n'/ ; }"
  text="${text//$'\t'/ }"
  printf ' %s ' "$text" | tr -s ' '
}

B='(^|[;&|(]|[[:space:]])'

# cmd is the whole command line. bare is the same line without the text of
# quoted messages, so `git commit -m "explain git push --force"` is judged as
# a commit. When a quoted string is itself run (handed to a shell, or holding
# a command substitution), its text is the command and stays in.
cmd="$(normalise "$raw")"
if [[ "$cmd" =~ ${B}((ba|z|da|k)?sh[[:space:]]+([^;&|]*[[:space:]])?-[a-zA-Z]*c|eval)[[:space:]] || "$raw" == *'$('* || "$raw" == *'`'* ]]; then
  bare_mode=all
else
  bare_mode=words
fi
if bare_raw="$(dequote "$bare_mode" "$raw")"; then
  bare="$(normalise "$bare_raw")"
else
  bare="$cmd"
fi

pending_ask=""

deny() {
  echo deny
  echo "$1"
  exit 0
}

# The first ask is kept and reported at the end, after every deny rule has run.
ask() { [[ -n "$pending_ask" ]] || pending_ask="$1"; }

matches() { [[ "$bare" =~ $1 ]]; }

# Start of a command: after a separator, a shell keyword or a wrapper.
S='([;&|({]|[[:space:]](then|do|else|sudo|command|exec|time|nohup|xargs)|^)[[:space:]]*'
# git's own options before the subcommand, including the two that take a value.
G='(-[Cc][[:space:]]+[^[:space:]]+[[:space:]]+|-[^[:space:]]+[[:space:]]+)*'
# What may follow the last character of a path.
END='([[:space:]]|[;&|)<>]|$)'
# Any earlier arguments of the same command.
ARGS='([^;&|]*[[:space:]])?'

is_protected() {
  case "$1" in
    main | master | trunk | production | release) return 0 ;;
  esac
  return 1
}

# for_each_git <subcommand> <function>: calls the function with the arguments
# of every `git ... <subcommand>` in the line (the text up to the next ; & |).
for_each_git() {
  local re="${B}git[[:space:]]+${G}($1)(([[:space:]][^;&|]*)?)([;&|]|\$)" rest="$bare" args
  while [[ "$rest" =~ $re ]]; do
    args="${BASH_REMATCH[4]}"
    rest="${rest#*"${BASH_REMATCH[0]}"}"
    "$2" "$args"
  done
}

# --- deny: never correct for an agent -------------------------------------------

# Recursive force-delete of the filesystem root, home, or the whole working tree,
# wherever it appears in the argument list.
rm_rf="${B}rm[[:space:]]+(-[a-zA-Z]*[rR][a-zA-Z]*f[a-zA-Z]*|-[a-zA-Z]*f[a-zA-Z]*[rR][a-zA-Z]*|-[rR][[:space:]]+-f|-f[[:space:]]+-[rR]|--recursive[[:space:]]+--force|--force[[:space:]]+--recursive)[[:space:]]+(--[[:space:]]+)?"
rm_target='((/|~|\$HOME|\$\{HOME\}|\.|\.\.)(/?\*|/)?|\*|(\./)?\.git/?)'
if matches "${rm_rf}${ARGS}${rm_target}${END}"; then
  deny "Refusing a recursive force-delete of the root, home or working directory. Delete the specific build output or directory you mean, by name."
fi

if matches "${B}git[[:space:]]+${G}(commit|push|merge|rebase|am|cherry-pick|revert)[[:space:]][^;&|]*--no-verify"; then
  deny "--no-verify skips the repository's checks. Run the checks, read the failure and fix it; if a check is wrong, say so and stop."
fi

check_commit() {
  # -n is the short form of --no-verify for commit, alone or in a cluster of
  # flags that take no value (-an), optionally ending in -m (-anm "message").
  if [[ " $1 " =~ [[:space:]]-[aesvqpzoi]*n[aesvqpzoi]*m?[[:space:]] ]]; then
    deny "git commit -n skips the repository's checks. Run the checks, read the failure and fix it; if a check is wrong, say so and stop."
  fi
}
for_each_git commit check_commit

current_branch=""
branch_known=""
check_push() {
  local words word skip="" remote="" dest
  local forced="" lease="" wide="" protected_dest="" implicit=""
  local refspecs=()

  read -ra words <<<"$1"
  for word in ${words[@]+"${words[@]}"}; do
    if [[ -n "$skip" ]]; then
      skip=""
      continue
    fi
    case "$word" in
      [0-9]'>'* | '>'* | '<'*)
        # A redirection. A bare operator takes the next word as its target.
        [[ "$word" =~ ^[0-9]*[\<\>]+$ ]] && skip=1
        ;;
      --force-with-lease* | --force-if-includes) lease=1 ;;
      --force) forced=1 ;;
      --delete | --mirror | --prune | --all | --branches) wide=1 ;;
      -o | --push-option | --repo | --receive-pack | --exec) skip=1 ;;
      --*) ;;
      -*)
        [[ "$word" == *f* ]] && forced=1
        [[ "$word" == *d* ]] && wide=1
        ;;
      *) if [[ -z "$remote" ]]; then remote="$word"; else refspecs+=("$word"); fi ;;
    esac
  done

  if [[ -z "$branch_known" ]]; then
    current_branch="${POLICY_CURRENT_BRANCH:-$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)}"
    branch_known=1
  fi

  # With no refspec git pushes the checked-out branch.
  if ((${#refspecs[@]} == 0)) && [[ -z "$wide" ]]; then
    refspecs=(HEAD)
  fi
  for word in ${refspecs[@]+"${refspecs[@]}"}; do
    if [[ "$word" == +* ]]; then
      forced=1
      word="${word#+}"
    fi
    [[ "$word" == :* ]] && wide=1
    dest="${word##*:}"
    if [[ "$dest" == HEAD || "$dest" == @ ]]; then
      dest="$current_branch"
      is_protected "$dest" && implicit=1
    fi
    is_protected "${dest#refs/heads/}" && protected_dest=1
  done

  if [[ -n "$forced" ]]; then
    deny "Force-pushing can destroy other people's commits. Merge or rebase onto the remote branch and push normally."
  fi
  if [[ -n "$implicit" ]]; then
    deny "You are on '$current_branch'. Create a feature branch (git switch -c <type>/<short-topic>), then push that and open a pull request."
  fi
  if [[ -n "$protected_dest" ]]; then
    deny "Direct pushes to a protected branch are not allowed. Push your feature branch and open a pull request."
  fi
  if [[ -n "$lease" ]]; then
    ask "Force-pushing (with lease) rewrites published history on the remote branch. Confirm that the branch is yours and nobody else has built on it."
  fi
  if [[ -n "$wide" ]]; then
    ask "This push deletes a remote branch or pushes every ref at once. Confirm that nobody else depends on what it changes."
  fi
  # A URL or a path instead of a configured remote sends the history somewhere
  # the repository does not name.
  if [[ "$remote" == *[:/]* ]]; then
    ask "This pushes to '$remote' rather than a configured remote. Confirm the destination."
  fi
}
for_each_git push check_push

if matches "${B}(curl|wget)[[:space:]][^|;&]*\|[[:space:]]*(sudo[[:space:]]+)?(ba|z|da|k)?sh([[:space:]]|\$)"; then
  deny "Piping a download into a shell runs unreviewed code. Download the script, read it, pin its checksum, then run it."
fi

if matches "${B}chmod[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*(0?777|a\+rwx)([[:space:]]|\$)"; then
  deny "World-writable permissions are never the fix. Grant the narrowest permission that works (for a script: chmod +x)."
fi

# Environment files. Example files hold no values, so they are taken out of
# the text first, one mention at a time; creating a .env from an example is the
# documented setup step and is taken out with them.
env_text="$(sed -E \
  -e 's#\.env\.(example|sample|template|dist)([^A-Za-z0-9_.-]|$)#ENV_EXAMPLE\2#g' \
  -e 's#(^|[;&|({ ])cp ((-[a-zA-Z]+ )*)[^ ;&|]*ENV_EXAMPLE [^ ;&|]+#\1#g' <<<"$bare")"
env_matches() { [[ "$env_text" =~ $1 ]]; }

ENVF='([^[:space:];&|<>=@]*/)?\.env(\.[A-Za-z0-9_.-]+)?'
GITDIR='([^[:space:];&|<>=@]*/)?\.git/[^[:space:];&|]*'
IN_PLACE='(-[a-zA-Z]*i[^[:space:]]*|--in-place[^[:space:]]*)'
REDIRECT="(>>?|${B}tee[[:space:]]+(-a[[:space:]]+)?)[[:space:]]*"

# Reading secret files through the shell (the Read tool is covered by
# path-policy.sh), including as an upload or a pull request body.
if env_matches "${B}(cat|less|more|head|tail|bat|nl|xxd|od|strings|base64|grep|rg|awk|sed|source|\.)[[:space:]]+${ARGS}${ENVF}${END}" \
  || env_matches "<[[:space:]]*${ENVF}${END}" \
  || env_matches "(@|--body-file[[:space:]=]+)${ENVF}${END}"; then
  deny "Environment files hold secrets and must not enter the conversation or leave the machine. Read variable names from .env.example; the values stay where they are."
fi

# Printing a credential from the environment puts it in the conversation.
# The shell expands a variable inside double quotes, so the echo rule reads
# the whole line, quoted text included.
SECRET_NAME='[A-Za-z0-9_]*(TOKEN|SECRET|PASSWORD|PASSWD|API_?KEY|PRIVATE_KEY|CREDENTIAL)[A-Za-z0-9_]*'
if matches "${B}printenv[[:space:]]+${ARGS}${SECRET_NAME}${END}" \
  || [[ "$cmd" =~ ${B}(echo|printf)[[:space:]][^\;\&\|]*\$\{?${SECRET_NAME} ]]; then
  deny "This prints a credential into the conversation. Use the variable where it is needed without displaying it; check that it is set with: test -n \"\$NAME\"."
fi

# Writing protected files through the shell, which would sidestep the edit hook.
if env_matches "${REDIRECT}(${ENVF}|${GITDIR})${END}" \
  || env_matches "${B}sed[[:space:]]+${ARGS}${IN_PLACE}[[:space:]]${ARGS}(${ENVF}|${GITDIR})${END}" \
  || env_matches "${S}(git[[:space:]]+)?(cp|mv|install|ln|truncate)[[:space:]]+${ARGS}(${ENVF}|${GITDIR})${END}"; then
  deny "Shell writes to .env files or the .git directory are blocked. Use git commands for repository state; secrets are provisioned by a human."
fi

# --- ask: legitimate, but irreversible or outward-facing ------------------------

# The same list as the governance paths in path-policy.sh.
GOV='(\.claude/settings[^[:space:]]*\.json|\.claude/hooks/|\.claude/agents/|\.github/workflows/|\.github/hooks/|\.github/CODEOWNERS|\.mcp\.json|scripts/agent-config/|scripts/dev/|(\./)?Makefile)'
if matches "${REDIRECT}[^[:space:];&|]*${GOV}" \
  || matches "${B}sed[[:space:]]+${ARGS}${IN_PLACE}[[:space:]][^;&|]*${GOV}" \
  || matches "${S}(git[[:space:]]+)?(mv|rm|truncate)[[:space:]][^;&|]*[[:space:]]${GOV}" \
  || matches "${S}chmod[[:space:]]+${ARGS}[^[:space:];&|]*-[rwxXst]*x[rwxXst]*[[:space:]][^;&|]*${GOV}" \
  || matches "${S}(cp|install|ln)[[:space:]]+${ARGS}[^[:space:];&|]*${GOV}[^[:space:];&|]*[[:space:]]*([;&|)]|\$)"; then
  ask "This command changes agent governance files (hooks, settings, agents, CI workflows, CODEOWNERS, MCP servers, the Makefile or the scripts behind it). A human must approve changes to the guardrails themselves."
fi

if matches "${B}git[[:space:]]+${G}(reset[[:space:]]+--hard|clean[[:space:]]+-[a-zA-Z]*f|checkout[[:space:]]+(--[[:space:]]+)?\.([[:space:]]|\$)|restore[[:space:]]+(--worktree[[:space:]]+)?\.([[:space:]]|\$)|stash[[:space:]]+(drop|clear)|branch[[:space:]]+-D|filter-branch|filter-repo)"; then
  ask "This discards uncommitted work or rewrites history and cannot be undone. Confirm that nothing in the working tree needs to be kept."
fi

if matches "${B}sudo[[:space:]]"; then
  ask "sudo changes the machine outside the repository. Confirm it is necessary, or find a project-local alternative."
fi

if matches "${B}(npm|pnpm|yarn|bun)[[:space:]]+publish|${B}cargo[[:space:]]+publish|${B}twine[[:space:]]+upload|${B}gem[[:space:]]+push|${B}docker[[:space:]]+push|${B}(terraform|tofu|pulumi)[[:space:]]+(apply|destroy|up)|${B}kubectl[[:space:]]+(apply|delete|replace|scale|rollout)|${B}helm[[:space:]]+(install|upgrade|uninstall|rollback)|${B}gh[[:space:]]+(release[[:space:]]+(create|delete)|pr[[:space:]]+merge|repo[[:space:]]+(delete|archive)|workflow[[:space:]]+run|secret[[:space:]]+set)|${B}(aws|gcloud|az)[[:space:]][^;&|]*[[:space:]](delete|destroy|terminate|remove|rm)([[:space:]-]|\$)"; then
  ask "Publishing, deploying, merging or deleting remote resources affects systems outside this repository. A human approves these steps."
fi

# SQL arrives inside a quoted argument, so this rule reads the whole line.
sql="(drop[[:space:]]+(table|database|schema)|truncate[[:space:]]+table|delete[[:space:]]+from[[:space:]]+[a-z0-9_.\"\`]+[[:space:]]*(;|\"|'|\$))"
shopt -s nocasematch
if [[ "$cmd" =~ $sql ]]; then
  ask "This looks like a destructive database statement. Confirm the target is a disposable local or test database."
fi
shopt -u nocasematch

if matches "${S}(printenv|env)[[:space:]]*([|>;&]|\$)"; then
  ask "Dumping the whole environment can put credentials into the conversation. Print only the variable you need."
fi

if [[ -n "$pending_ask" ]]; then
  echo ask
  echo "$pending_ask"
  exit 0
fi

echo allow
