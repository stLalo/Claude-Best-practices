---
name: write-adr
description: Records an architectural decision as an ADR in docs/adr using the project's template and numbering. Use when a change introduces or replaces a dependency, framework, data model, protocol, service boundary or cross-cutting convention, when a past decision is reversed, or when asked why something is built the way it is and no record exists.
argument-hint: "<short title of the decision>"
---

# Write an architecture decision record

Process and statuses: `docs/adr/README.md`. Template:
`docs/adr/template.md`.

## Steps

1. Check that no existing ADR already covers the decision
   (`docs/adr/README.md` index, then search `docs/adr/`). If one does and the
   decision is changing, the new ADR supersedes it.

2. Take the next number: the highest `NNNN` in `docs/adr/` plus one. Create
   `docs/adr/NNNN-<kebab-title>.md` from the template. Title: $ARGUMENTS.

3. Fill it in:
   - Context: the problem and the forces at play, as facts. A reader in two
     years should understand why this needed deciding.
   - Decision drivers: what matters most, in priority order.
   - Considered options: at least two real ones, each with its honest
     advantages and drawbacks.
   - Decision outcome: the choice and the reason it wins on the drivers.
   - Consequences: what gets better, what gets worse, what follows.
   - Confirmation: how compliance is checked (a test, a lint rule, a CI
     check, a review item). A decision nobody can check will drift.

4. Set the status. An agent writes `proposed`. A human changes it to
   `accepted`.

5. When superseding: set the old ADR's status to `superseded by NNNN` and
   leave the rest of it unchanged.

6. Add a row to the index table in `docs/adr/README.md` and run
   `make docs-check`.

## Rules

- One decision per record. Keep it to about a page.
- Record decisions, not designs: the how goes in the spec and plan.
- Never rewrite an accepted record. History is the point.

## Output

The ADR path, its status, the ADR it supersedes if any, and the question the
human needs to answer to accept it.
