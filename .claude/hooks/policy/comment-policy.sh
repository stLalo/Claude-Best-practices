#!/usr/bin/env bash
# Checks newly written code against the comment rules in
# docs/standards/code-comments.md.
#
# Usage:  comment-policy.sh <path>   (new or changed text on stdin)
# Output: zero or more lines "block|<message>" or "warn|<message>".
#         block = the change is defective and must be fixed now.
#         warn  = a rule of style; fix it unless there is a stated reason.
# Always exits 0.

set -uo pipefail

path="${1:-}"

# Only source code is checked. Prose files legitimately contain these phrases.
case "$path" in
  *.md|*.mdx|*.txt|*.rst|*.adoc|*.json|*.lock|*.csv|*.svg|*.html) exit 0 ;;
  .claude/hooks/policy/*|scripts/agent-config/tests/*|*/fixtures/*|*/testdata/*|*/__snapshots__/*) exit 0 ;;
esac

text="$(cat)"
[[ -n "$text" ]] || exit 0

# A comment opener at the start of a line or after code.
C='(^|[[:space:]])(//|#|/\*|\*|--|<!--|;;|%)[[:space:]]*'

first_match() {
  grep -m1 -niE -- "$1" <<<"$text" | cut -c1-160
}

# Elided code: the file is now broken or incomplete.
# The phrase must be the whole comment: "Existing code paths rely on this
# header." is a sentence about the code, not a stand-in for it.
TAIL='([[:space:]]+(here|goes here|omitted|unchanged|as before|as is|(remains?|stays?|is) (here|the same|unchanged|as before|as is)))*[[:space:]]*(\.|…)*[[:space:]]*(\*/|-->)?[[:space:]]*$'
hit="$(first_match "${C}(\.\.\.|…)?[[:space:]]*((the )?(rest|remainder) of (the |this )?(code|file|function|implementation|class|method)|existing (code|implementation|logic)|(previous|other|remaining) (code|methods|functions|imports)|(your|actual) (code|implementation|logic)|implementation|same as (before|above))${TAIL}")"
if [[ -n "$hit" ]]; then
  echo "block|Placeholder comment instead of code (line $hit). Write the complete code; never elide existing code with a comment."
fi

# Narration of the edit: belongs in the commit message.
hit="$(first_match "${C}(added|removed|changed|updated|fixed|modified|refactored|renamed|moved|replaced|deleted|new)[[:space:]:].*\b(as requested|per (the )?(review|request|feedback|ticket|user)|from the (review|pr)|in this (change|commit|pr))")"
if [[ -z "$hit" ]]; then
  hit="$(first_match "${C}(added|removed|changed|updated|modified|refactored|renamed|replaced|deleted)[[:space:]]+(this|the|a|an|to|from|for|by|in|so|[a-z_]+\(\))[[:space:]]")"
fi
if [[ -n "$hit" ]]; then
  echo "warn|Comment narrates the edit rather than the code (line $hit). Describe why the code is the way it is; the history of the change goes in the commit message."
fi

# Tool attribution.
# The name must end the phrase: "created with cursor.execute" is about a
# database cursor.
hit="$(first_match "${C}.*\b(generated|written|created|authored|produced|suggested)[[:space:]]+(by|with|using)[[:space:]]+(claude|copilot|chatgpt|gpt-?[0-9]*|codex|gemini|cursor|an? ai|ai|an? llm|llm)([^A-Za-z0-9_.(]|\.[[:space:]]|\.?\$)")"
if [[ -n "$hit" ]]; then
  echo "warn|Comment attributes the code to an AI tool (line $hit). Authorship lives in git metadata, not in source comments."
fi

# TODO / FIXME without an issue reference.
hit="$(grep -nE -- "${C}.*\b(TODO|FIXME|HACK|XXX)\b" <<<"$text" | grep -vE '\b(TODO|FIXME|HACK|XXX)\((#[0-9]+|[A-Z][A-Z0-9]+-[0-9]+)\)' | head -n 1 | cut -c1-160)"
if [[ -n "$hit" ]]; then
  echo "warn|TODO without a tracked reference (line $hit). Use TODO(#123) or TODO(ABC-123), or finish the work now."
fi
