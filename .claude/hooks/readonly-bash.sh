#!/usr/bin/env bash
# PreToolUse (Bash) for read-only subagents such as the reviewers.
#
# Tool lists decide that a reviewer has a shell; this decides what the shell
# may do: inspect the repository and its history, nothing else. Every command
# in a pipeline or sequence must start with an allowed read-only program.
# A guardrail for honest mistakes, not a sandbox.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

require_jq
read_input

command="$(field '.tool_input.command')"
[[ -n "$command" ]] || exit 0

refuse() {
  pretool_decision deny "This agent is read-only. $1 Report what you need to the coordinator instead."
  exit 0
}

# Redirections to files, command substitution and background jobs can write or
# hide work. Discarding or merging stderr is harmless and stays allowed.
stripped="$(sed -E 's/[0-9]*>&[0-9]+//g; s#[0-9]*>[[:space:]]*/dev/null##g' <<<"$command")"
case "$stripped" in
  *'>'*) refuse "Writing to files through redirection is not allowed." ;;
  *'$('* | *'`'*) refuse "Command substitution is not allowed." ;;
esac

allowed_git='status|diff|log|show|blame|ls-files|ls-tree|rev-parse|rev-list|merge-base|describe|shortlog|grep|cat-file|name-rev|for-each-ref'
allowed_gh='(pr|issue|run|release) (view|list|diff|checks|status)'
allowed_tools='ls|cat|head|tail|wc|grep|rg|sort|uniq|cut|tr|jq|file|stat|diff|tree|pwd|true|echo|printf|test|column|nl'

while IFS= read -r segment; do
  segment="$(sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//' <<<"$segment")"
  [[ -n "$segment" ]] || continue
  if grep -qE "^git( -C [^[:space:]]+| --no-pager)* ($allowed_git)([[:space:]]|$)" <<<"$segment"; then
    grep -qE -- '--output(=|[[:space:]])' <<<"$segment" && refuse "'git --output' writes a file."
    continue
  fi
  grep -qE "^git( --no-pager)? branch( (--show-current|-a|-r|-v|-vv|--list|--contains [^[:space:]]+))*$" <<<"$segment" && continue
  grep -qE "^gh $allowed_gh([[:space:]]|$)" <<<"$segment" && continue
  grep -qE "^($allowed_tools)([[:space:]]|$)" <<<"$segment" && continue
  if grep -qE '^find([[:space:]]|$)' <<<"$segment"; then
    grep -qE -- '-(delete|exec|execdir|ok|okdir|fprint|fprintf|fls)' <<<"$segment" && refuse "'find' with an action that runs commands or writes is not allowed."
    continue
  fi
  if grep -qE '^sed([[:space:]]|$)' <<<"$segment"; then
    grep -qE -- '(^|[[:space:]])(-i|--in-place)' <<<"$segment" && refuse "'sed -i' edits files."
    continue
  fi
  refuse "'${segment%% *}' is not on the read-only command list (git inspection, gh view/list/diff, and text tools such as cat, grep, rg, jq, find)."
done < <(sed -E 's/(\|\||&&|;|\||&)/\n/g' <<<"$stripped")

exit 0
