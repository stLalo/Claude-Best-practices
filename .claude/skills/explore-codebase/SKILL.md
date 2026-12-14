---
name: explore-codebase
description: Read-only investigation of how something works in this codebase, run in a separate context so the main conversation receives only the conclusion. Use to find where behaviour is implemented, trace a call path or data flow, list the callers of an interface, or map the files a change would touch before planning it.
argument-hint: "<question about the codebase>"
context: fork
agent: Explore
---

Investigate this question about the repository and report the answer:

$ARGUMENTS

Method:

1. Start from the map: `AGENTS.md`, `docs/index.md` and
   `docs/architecture/overview.md`. Use them to choose where to look, then
   confirm everything against the code. Where a document and the code
   disagree, the code is right; report the discrepancy.
2. Search by several names for the same thing (the noun, the verb, the route,
   the table, the error message). Follow imports and call sites in both
   directions.
3. Trace at least one real path end to end before answering.
4. Read tests for the area: they show intended behaviour and edge cases.

Report:

- Answer: the direct answer in two to five sentences.
- Key locations: `path:line` with one line each on what happens there.
- Flow: the call or data path, in order, when the question is about how.
- Conventions observed: patterns a change in this area should follow.
- Uncertain or not found: what you could not confirm, and where you looked.
- Doc discrepancies: places where documentation and code disagree.

Keep the report under about 60 lines. Cite locations instead of pasting code.
Change nothing.
