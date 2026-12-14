# Specs

A spec states **what** a change must do and **why**, in terms a reviewer can
test. It does not say how the change will be built; that is the plan's job
([plans/README.md](../plans/README.md)).

A spec exists so that the human and the agent agree on the target before any
design or code, and so that `acceptance-verifier` has something objective to
check the finished work against.

## When a spec is required

| Tier | Spec |
| --- | --- |
| 0 (trivial) | None. The request is the requirement. |
| 1 (standard) | Required; short is fine, often under a page. |
| 2 (high-risk) | Required, with constraints, risks and failure cases written out. |

Tiers are defined in [risk-tiers.md](../workflow/risk-tiers.md). When a tier 0
change grows into behaviour, write the spec at that point.

## Naming

`docs/specs/YYYY-MM-DD-<slug>.md`, dated when the spec is first written, for
example `2026-12-14-refund-balance-check.md`. The plan for the same change
uses the same date and slug.

## How a spec is written

Run `/plan-change`. It:

1. Interviews you about the problem, the users, the goals and what is out of
   scope, one question at a time, and reads the relevant code so it does not
   ask what the repository already answers.
2. Has `architect` draft the spec from [template.md](template.md).
3. Stops for your approval.

You can also copy the template and write it by hand.

## What makes a spec usable

- **Requirements are numbered and testable.** "Fast" is not testable; "returns
  within 200 ms for 1,000 rows" is.
- **Acceptance criteria are written as Given / When / Then**, one observable
  outcome each. Each becomes at least one test.
- **Non-goals are explicit.** They stop the implementation growing.
- **Open questions are listed**, not silently resolved by a guess.
- **It says nothing about implementation** unless a constraint requires it
  (for example "must use the existing queue").
- **It contains no secrets or personal data**, including in examples.

## Lifecycle

| State | Meaning |
| --- | --- |
| Draft | Being written; open questions remain |
| Approved | A human has approved it; planning may start |
| Implemented | The change is merged; the spec is the record of what was asked |
| Superseded | Replaced by a later spec, which it links to |

Record the state in the spec's header.

**Approval is a human gate.** An agent does not start the plan until a human
has approved the spec ([adlc.md](../workflow/adlc.md)). If requirements change
after approval, update the spec, note the change in its header and ask for
approval again; do not let the code and the spec drift apart.

Specs are kept after the change merges. They are not updated to track later
changes to the code; a later change gets its own spec. For how the system
works today, read the architecture pages and the code, not old specs.

## How a spec is used later

| Phase | Use |
| --- | --- |
| Plan | Each task traces to a requirement |
| Implement | Each acceptance criterion becomes a test, written first |
| Verify and review | `acceptance-verifier` checks each criterion and reports the evidence |
| Pull request | The description links the spec and states the tier |

Related: [documentation.md](../standards/documentation.md) for choosing
between a spec, a plan and an ADR.
