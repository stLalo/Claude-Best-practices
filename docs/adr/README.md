# Architecture decision records

An architecture decision record (ADR) captures one decision that constrains
future work: the context, the options considered, the choice and its
consequences. ADRs answer "why is it like this?" for people and agents who
were not there, and stop settled questions being reopened by accident.

Records use the MADR format. Copy [template.md](template.md), or run
`/write-adr`, which fills it in from the conversation and the code.

## When to write one

Write an ADR when a decision:

- chooses a technology, framework, protocol or data store
- sets a pattern or boundary other code must follow
- trades one quality for another (speed for safety, flexibility for
  simplicity) in a way a later reader could reasonably question
- changes how agents are governed in this repository
- reverses or replaces an earlier ADR

Do not write one for a choice that is local to a change and easy to reverse;
the plan's decision log is the place for those
([plans/README.md](../plans/README.md)).

An architectural decision in a tier 1 or 2 change needs its ADR approved by a
human before implementation starts ([adlc.md](../workflow/adlc.md)).

## Naming and numbering

`NNNN-kebab-case-title.md`, numbered in sequence from `0001`. Numbers are never
reused. The title states the decision, not the question:
`0003-stack-agnostic-command-contract.md`.

## Status

| Status | Meaning |
| --- | --- |
| `proposed` | Under discussion; not yet binding |
| `accepted` | In force; code and agents follow it |
| `superseded by NNNN` | Replaced by a later record; kept for history |
| `deprecated` | No longer applies, and nothing replaced it |

## Accepted records are history

Do not rewrite an accepted ADR to reflect a new decision. Write a new record
that supersedes it, and change only the old record's status line to
`superseded by NNNN`. Corrections that do not change the decision (a typo, a
broken link) are fine.

This matters for agents in particular: a record edited in place loses the
reasoning that explains code written under the old decision.

## Confirmation

Every record ends its decision with a "Confirmation" line saying how
compliance is checked: a test, a `make` target, a CI check or a review item.
A decision with no confirmation is a preference. Prefer a deterministic check
([golden principle 2](../golden-principles.md)).

## Index

| ADR | Title | Status |
| --- | --- | --- |
| [0001](0001-record-architecture-decisions.md) | Record architecture decisions | accepted |
| [0002](0002-agents-md-as-canonical-instructions.md) | AGENTS.md is the canonical instruction file | accepted |
| [0003](0003-stack-agnostic-command-contract.md) | Stack-agnostic command contract | accepted |
| [0004](0004-deterministic-gates-in-hooks.md) | Deterministic gates in hooks | accepted |
| [0005](0005-single-source-for-rules-and-agents.md) | Single source for rules and agents | accepted |

Add a row when you add a record. `make docs-check` fails if a record is not
reachable from this index.

<!-- ADOPT: records 0002 to 0005 document this template's own design. Keep them if you keep the design; add your project's decisions from 0006. -->
