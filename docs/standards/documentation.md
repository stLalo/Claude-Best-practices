# Documentation

What gets documented, where it lives, and how it stays true. The short form
loads from `.claude/rules/documentation.md` when a documentation file is
edited.

Agents treat documentation as instructions. A wrong page produces wrong code,
so accuracy and findability matter more than volume.

## What goes where

Each fact has one home. Pick it from this table before writing.

| Location | Holds | Does not hold |
| --- | --- | --- |
| [AGENTS.md](../../AGENTS.md) | What every agent needs in every session: commands, boundaries, the map of `docs/` | Anything needed only for some tasks |
| [CLAUDE.md](../../CLAUDE.md) | The import of `AGENTS.md` plus notes that apply only to Claude Code | Shared content |
| `.claude/rules/` | Conventions for files matching a path pattern, in a few lines | Rationale and long examples (link to `docs/standards/`) |
| `.claude/skills/` | Procedures: ordered steps to carry out a task | Background knowledge |
| `docs/architecture/` | How the system is structured today and why | History of how it got there |
| `docs/adr/` | One decision per record, with options and consequences | Designs still under discussion |
| `docs/specs/` | What a change must do and why, with acceptance criteria | How it will be built |
| `docs/plans/` | How a change is being built: tasks, progress, decisions | Lasting reference material |
| `docs/guides/` | How to do a task: set up, run tests, adopt, extend | Reference tables |
| `docs/runbooks/` | What to do when something specific goes wrong | General explanation |
| `docs/reference/` | Lookup material: maps, tables, compatibility, sources | Narrative |
| `docs/standards/`, `docs/security/`, `docs/workflow/` | The rules of working here and their reasons | Project-specific architecture |
| Code doc comments | The contract of an exported symbol | Design history |
| [README.md](../../README.md) | What the project is and how to start | Detail that belongs in `docs/` |
| `CHANGELOG.md` | Changes users and operators notice, per release | Internal refactors |

If two locations seem to fit, put the fact in the more specific one and link
to it from the other.

## Spec, plan or ADR

| Write | When | Lifetime |
| --- | --- | --- |
| A spec | Before a tier 1 or 2 change, to agree what and why | Kept as the record of what was asked |
| A plan | After the spec is approved, to agree how and track progress | Living while active, then moved to `docs/plans/completed/` |
| An ADR | When a decision constrains future work: a technology, a pattern, a boundary, a trade-off others must respect | Permanent; superseded, never rewritten |

A change can need all three. The spec says what; the ADR records the one
decision that will outlive the change; the plan lists the steps.

## Reachability

Every file under `docs/` is linked from [index.md](../index.md) or from a page
that is. An unlinked page is invisible to an agent navigating from the map.

`make docs-check` fails on broken relative links and on orphaned pages. It
runs as part of `make verify`, so CI rejects a pull request that breaks the
map. When you add a page, add its link in the same change.

## Freshness

- **Same change.** When code changes behaviour, a command, a path or a name,
  the documents that mention it change in the same pull request. Use
  `/update-docs`, which delegates to `docs-writer`.
- **Code wins.** When a document and the code disagree, the code and tests are
  right. Fix the document, or open an issue if the fix is out of scope.
- **Scheduled gardening.** The `docs-gardening.yml` workflow and the
  `/garden-docs` skill look for stale references, orphans and contradictions.
- **Delete freely.** A page nobody maintains is removed, not left to mislead.

## Style

- Lead with the answer. The first lines say what the page is for and what the
  reader should do.
- One topic per file. Split a page that covers two.
- Short sentences, present tense, active voice, second person for
  instructions.
- Tell the reader what to do, and why. A reason lets them handle the case the
  page did not anticipate.
- Put commands in code blocks that can be pasted unchanged. Put paths,
  commands and identifiers in backticks.
- Use tables for lookup, numbered lists for sequences, prose for reasoning.
- Use relative links between documents.
- Mark what an adopting repository must fill in with
  `<!-- ADOPT: what to fill in -->`.
- No secrets, personal data or internal hostnames, including in examples.

## Verify what you write

Before committing a page:

1. Run every command it contains.
2. Open every path it names.
3. Check every flag, target and file name against the source.
4. Run `make docs-check`.

A page with an unverified command is marked as such or not merged.
Documentation that is wrong is worse than documentation that is missing.

## Decision records are history

An accepted ADR is not edited to reflect a new decision. Write a new record
that supersedes it and update the old one's status line only. See
[adr/README.md](../adr/README.md).

Related: [code-comments.md](code-comments.md) for comments in source,
[context-management.md](../workflow/context-management.md) for how these
layers load.
