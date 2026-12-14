# 0001. Record architecture decisions

- Status: accepted
- Date: 2026-12-14
- Deciders: repository maintainers

## Context and problem statement

Decisions that shape a codebase are usually made in conversations and pull
request threads, then forgotten. People who join later, and agents in every
new session, see the result without the reasoning. They either follow a
pattern without knowing its limits or undo it without knowing what it
protected. How should this repository keep decisions so that both people and
agents can find and rely on them?

## Decision drivers

- Agents start each session with no memory; the reasoning must be in the
  repository.
- A record must be quick to write, or it will not be written.
- A record must say how it is checked, or it will not be followed.
- History must stay intact so old code can be understood.

## Considered options

1. Keep decisions in pull request descriptions and commit messages only.
2. Keep one long design document, edited as decisions change.
3. Keep one short record per decision in the repository, in MADR format.

## Decision outcome

Chosen option: **one record per decision in `docs/adr/`, in MADR format**,
because it is the only option where a decision is findable by path, small
enough to load into an agent's context alone, and preserved when it is
replaced.

### Consequences

- Good: an agent asked to change an area can read the records that constrain
  it before planning.
- Good: superseding instead of editing keeps the reasoning behind existing
  code.
- Good: the "Confirmation" line connects each decision to a check.
- Bad: writing a record adds a step to architectural changes.
- Bad: records can go stale if a decision changes without a new record;
  review must catch this.

### Confirmation

- `make docs-check` fails when a record is not linked from
  [README.md](README.md) or contains a broken link.
- `code-reviewer` flags an architectural decision in a diff that has no
  record, using the checklist in [REVIEW.md](../../REVIEW.md).
- The plan template asks for the ADR link when a change is architectural.

## Pros and cons of the options

### Pull request descriptions and commit messages only

- Good, because it needs no new habit.
- Bad, because decisions are scattered and not loaded by agents unless they
  search history.
- Bad, because there is no single statement of what is currently in force.

### One long design document

- Good, because everything is in one place.
- Bad, because it grows past what is useful to load, and edits erase history.
- Bad, because concurrent changes conflict in one file.

### One record per decision (MADR)

- Good, because each record is small, addressable and immutable once
  accepted.
- Good, because the format is widely known and has a field for confirmation.
- Bad, because the index must be maintained.

## More information

- Format: MADR (Markdown Architectural Decision Records).
- Procedure, naming and statuses: [README.md](README.md).
- Template: [template.md](template.md). Skill: `/write-adr`.
- When a spec, a plan or an ADR is the right document:
  [documentation.md](../standards/documentation.md).
