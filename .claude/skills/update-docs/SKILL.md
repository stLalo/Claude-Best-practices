---
name: update-docs
description: Brings documentation in line with a code change - guides, reference pages, README, changelog, ADR index and source doc comments. Use after changing behaviour, interfaces, configuration, commands or setup steps, before opening a pull request, or when asked to document something.
argument-hint: "[base ref or topic]"
---

# Update the docs for a change

Standard: `docs/standards/documentation.md`. Map: `docs/index.md`.

## 1. Find what the change made wrong

List what changed that a reader could depend on: commands, flags,
configuration keys, environment variables, endpoints, file paths, behaviour,
setup steps, architecture. Search for each name in `docs/`, `README.md`,
`AGENTS.md`, `.claude/rules/` and `.claude/skills/`.

## 2. Update the prose docs

Delegate to the `docs-writer` agent with the base ref, the spec or plan path
and your list from step 1. It edits `docs/`, `README.md` and `CHANGELOG.md`
and verifies each command and path it writes.

## 3. Update what the docs-writer cannot

Apply these yourself, guided by its "Needs change elsewhere" list:

- Doc comments on exported symbols whose behaviour, parameters or errors
  changed (`docs/standards/code-comments.md`).
- `AGENTS.md`, only when a command, boundary or pointer that every session
  needs has changed. Keep it short; detail belongs in `docs/`.
- Rules in `.claude/rules/` when a convention changed, then
  `make sync-agent-config` to regenerate the mirrored files.
- An ADR when the change made or reversed an architectural decision
  (`/write-adr`).

## 4. Check

```bash
make docs-check
make agent-config-check
```

Fix broken links, orphan pages and drift. Read the changed pages once more
as someone who has never seen the code.

## Report

Files updated and why, pages created and where they are linked from,
statements you could not verify, and the results of both checks.
