# Spec: <title>

<!-- Copy to docs/specs/YYYY-MM-DD-<slug>.md. State what and why; leave how to the plan. Delete these comments when done. -->

- State: draft <!-- draft | approved | implemented | superseded by <link> -->
- Date: YYYY-MM-DD
- Risk tier: <!-- 1 or 2, with the reason; see docs/workflow/risk-tiers.md -->
- Issue: <!-- link or number -->
- Approved by: <!-- role or handle, and date; empty until approved -->

## Problem

<!-- What is wrong or missing today, for whom, and what it costs. Facts a reader can check: an error, a measurement, a user report. Two to five sentences. -->

## Goals

<!-- The outcomes that make this change a success. -->

- <!-- goal 1 -->
- <!-- goal 2 -->

## Non-goals

<!-- Things a reader might expect that this change deliberately does not do. -->

- <!-- non-goal 1 -->

## Users and scenarios

<!-- Who is affected and the situations they are in. One short scenario per kind of user. -->

- As a <!-- kind of user -->, I <!-- situation -->, so that <!-- outcome -->.

## Requirements

<!-- Numbered and testable. Each one can be shown true or false. Use "must" for required behaviour. -->

1. The system must <!-- ... -->.
2. The system must <!-- ... -->.
3. <!-- ... -->

## Acceptance criteria

<!-- One observable outcome each. Every requirement has at least one criterion; every criterion becomes at least one test. Include the failure cases. -->

- **AC1** (requirement 1)
  - Given <!-- starting state -->
  - When <!-- action -->
  - Then <!-- observable result -->
- **AC2** (requirement 1, error path)
  - Given <!-- ... -->
  - When <!-- ... -->
  - Then <!-- ... -->
- **AC3** (requirement 2)
  - Given <!-- ... -->
  - When <!-- ... -->
  - Then <!-- ... -->

## Constraints

<!-- Limits the solution must respect: compatibility, performance, security, privacy, regulatory, dependencies that may or may not be used, existing ADRs that apply (link them). -->

- <!-- constraint 1 -->

## Risks

<!-- What could go wrong for users or operators, and what would reduce it. For tier 2, include security and data risks and how a failure would be detected. -->

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| <!-- ... --> | | | |

## Open questions

<!-- Decisions still needed, each with who can answer. Empty before approval, or each one explicitly deferred. -->

- [ ] <!-- question; who decides -->

## Out of scope

<!-- Related work that was considered and left for later, with an issue link where one exists. -->

- <!-- ... -->
