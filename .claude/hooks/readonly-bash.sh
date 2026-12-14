#!/usr/bin/env bash
# PreToolUse (Bash) for read-only subagents such as the reviewers.
#
# Tool lists decide that a reviewer has a shell; this decides what the shell
# may do: inspect the repository and its history, nothing else. Every command
# in a pipeline or sequence must start with an allowed read-only program.
# A guardrail for honest mistakes, not a sandbox.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/shell-text.sh"

require_jq
read_input

command="$(field '.tool_input.command')"
[[ -n "$command" ]] || exit 0

refuse() {
  pretool_decision deny "This agent is read-only. $1 Report what you need to the coordinator instead."
  exit 0
}

# Substitutions run commands this script never sees, even inside double quotes.
case "$command" in
  *'$('* | *'`'* | *'<('* | *'>('*) refuse "Command and process substitution are not allowed." ;;
esac

# Quoted strings are arguments, not commands: a "|" or ">" inside one must not
# split the line or look like a redirection.
plain="$(dequote drop "$command")" || refuse "The command has an unterminated quote."

# Redirections to files and background jobs can write or hide work.
# Discarding or merging stderr is harmless and stays allowed.
stripped="$(sed -E 's/[0-9]*>&[0-9]+//g; s#[0-9]*>[[:space:]]*/dev/null##g' <<<"$plain")"
case "$stripped" in
  *'>'*) refuse "Writing to files through redirection is not allowed." ;;
esac

allowed_git='status|diff|log|show|blame|ls-files|ls-tree|rev-parse|rev-list|merge-base|describe|shortlog|grep|cat-file|name-rev|for-each-ref'
allowed_gh='(pr|issue|run|release) (view|list|diff|checks|status)'
allowed_tools='ls|cat|head|tail|wc|grep|rg|sort|uniq|cut|tr|jq|file|stat|diff|tree|pwd|true|echo|printf|test|column|nl'

has() { grep -qE -- "$1" <<<"$segment"; }

# sed is allowed for one thing: printing a line range. The script is quoted,
# so the ranges are counted in the original text and matched to the segments.
sed_ranges=$(($(grep -oE "sed -n ['\"]?[0-9]+(,([0-9]+|\\\$))?p['\"]? " <<<"$command " | wc -l)))

# Split on ; & | with a real newline (BSD sed cannot write one in a replacement).
while IFS= read -r segment; do
  segment="${segment#"${segment%%[![:space:]]*}"}"
  segment="${segment%"${segment##*[![:space:]]}"}"
  [[ -n "$segment" ]] || continue
  if has "^git( -C [^[:space:]]+| --no-pager)* ($allowed_git)([[:space:]]|$)"; then
    has '--output(=|[[:space:]])' && refuse "'git --output' writes a file."
    has '[[:space:]](-O|--open-files-in-pager)' && refuse "'git grep -O' runs a program."
    has '[[:space:]]--ext-diff' && refuse "'git --ext-diff' runs a program."
    continue
  fi
  has "^git( --no-pager)? branch( (--show-current|-a|-r|-v|-vv|--list|--contains [^[:space:]]+))*$" && continue
  has "^gh $allowed_gh([[:space:]]|$)" && continue
  if has "^($allowed_tools)([[:space:]]|$)"; then
    case "${segment%% *}" in
      sort) has '[[:space:]](-[a-zA-Z]*o|--output)' && refuse "'sort -o' writes a file." ;;
      tree) has '[[:space:]]-o([[:space:]]|$)' && refuse "'tree -o' writes a file." ;;
      rg) has '[[:space:]]--pre([=[:space:]]|$)' && refuse "'rg --pre' runs a program." ;;
      file) has '[[:space:]](-[a-zA-Z]*C|--compile)' && refuse "'file -C' writes a file." ;;
      uniq) has '^uniq( -[^[:space:]]+)*( [^-[:space:]][^[:space:]]*){2}' && refuse "'uniq' with two file names writes the second." ;;
    esac
    continue
  fi
  if has '^find([[:space:]]|$)'; then
    has '-(delete|exec|execdir|ok|okdir|fprint|fprintf|fls)' && refuse "'find' with an action that runs commands or writes is not allowed."
    continue
  fi
  if has '^sed -n [^[:space:]]+( |$)' && ((sed_ranges > 0)); then
    sed_ranges=$((sed_ranges - 1))
    continue
  fi
  has '^sed([[:space:]]|$)' && refuse "'sed' is allowed only to print a line range: sed -n '10,20p' <file>. Use the Read tool for anything else."
  refuse "'${segment%% *}' is not on the read-only command list (git inspection, gh view/list/diff, and text tools such as cat, grep, rg, jq, find)."
done <<<"${stripped//[;&|]/$'\n'}"

exit 0
