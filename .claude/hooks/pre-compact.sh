#!/usr/bin/env bash
# PreCompact: plain stdout from this hook becomes extra instructions for the
# compaction summary. Summaries lose exact values first, so name what must
# survive verbatim.

cat <<'TEXT'
When summarizing, preserve these verbatim rather than paraphrasing:
- the task's acceptance criteria and any constraint the user stated
- the path of the active plan in docs/plans/active/ and which steps are done
- every file path created or modified, and the current branch name
- exact names of failing tests and the exact text of unresolved errors
- decisions made and the reason for each, including approaches that were rejected
- numbers, versions, identifiers and commands that were established as correct
Drop exploratory tool output that did not lead to a decision.
TEXT
