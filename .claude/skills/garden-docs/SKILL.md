---
name: garden-docs
description: Finds and fixes documentation that has drifted from the code - stale commands and paths, broken links, orphan pages, contradictions, and plans or ADRs in the wrong state. Use on a schedule, after a large refactor, when an agent was misled by a document, or when asked to audit or clean up the docs.
argument-hint: "[directory or topic to focus on]"
---

# Garden the docs

Agents act on what the docs say, so a stale page causes wrong work. This
skill is the routine that keeps the knowledge base true. Standard:
`docs/standards/documentation.md`.

Focus: $ARGUMENTS (default: all of `docs/`, `README.md` and `AGENTS.md`).

## 1. Mechanical checks

```bash
make docs-check
```

Fix every broken link and orphan page it reports.

## 2. Truth checks

For each page in scope, verify against the repository:

- Commands: each one exists (a `make` target, a script, a package script)
  and runs. Run the safe ones.
- Paths and names: each file, directory, function, flag, environment
  variable and configuration key still exists under that name.
- Behaviour: statements about what the system does match the code and tests.
- Cross-document consistency: no two pages state the same fact differently.
  Keep one home for the fact and link to it from the other.

## 3. Lifecycle checks

- `docs/plans/active/`: plans whose work is merged move to
  `docs/plans/completed/`; plans untouched for a long time are flagged for a
  human to continue or close.
- `docs/adr/`: the index lists every record; superseded records say what
  superseded them; nothing accepted has been rewritten.
- `AGENTS.md`: still short, still true, every pointer resolves. Remove a
  line no agent needs.
- Placeholders marked `<!-- ADOPT: ... -->` that are still unfilled are
  listed for the human.

## 4. Fix or flag

Fix what you can verify. Where you cannot tell which of code or document is
right, do not guess: record it as a question. Split unrelated fixes into
separate commits. Use the `docs-writer` agent for rewrites of whole pages.

## Report

```
Checked: n pages
Fixed: file - what was wrong - what it says now
Flagged for a human: file - the question
Unfilled placeholders: file - what is missing
docs-check: PASS | FAIL
```
