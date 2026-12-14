---
# GENERATED from .claude/rules/documentation.md - edit that file, then run: make sync-agent-config
applyTo: "docs/**/*.md,README.md,ARCHITECTURE.md,CONTRIBUTING.md,SECURITY.md,CHANGELOG.md"
---

# Documentation

Standard: `docs/standards/documentation.md`. Map of the knowledge base:
`docs/index.md`.

- Document what the code cannot say: intent, rationale, invariants, operating
  procedures and gotchas. Leave out what a reader gets faster from the code.
- One topic per file. Link to the single place a fact lives instead of
  restating it.
- Every new file under `docs/` is linked from `docs/index.md` or from a page
  that is; `make docs-check` fails on orphans and broken links.
- Verify every command, path, flag and name you write by running or opening
  it. Documentation that is wrong is worse than documentation that is missing,
  because agents follow it.
- Lead with the answer. Use short sentences, the present tense and the active
  voice; put commands in code blocks that can be pasted as they are.
- An accepted decision record is history: supersede it with a new record
  instead of rewriting it.
- When code and a document disagree, the code and tests are right. Fix the
  document in the same change, or open an issue if the fix is out of scope.
