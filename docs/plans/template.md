# Plan: <title>

<!-- Copy to docs/plans/active/YYYY-MM-DD-<slug>.md. Write it so an agent with no other context can carry it out. Keep the logs at the bottom current while working. Delete these comments when done. -->

- State: draft <!-- draft | approved | in progress | completed -->
- Date: YYYY-MM-DD
- Spec: <!-- link to docs/specs/YYYY-MM-DD-<slug>.md -->
- Risk tier: <!-- 1 or 2; see docs/workflow/risk-tiers.md -->
- ADR: <!-- link when the change includes an architectural decision; otherwise "none" -->
- Branch: <!-- branch name -->
- Approved by: <!-- role or handle, and date; empty until approved -->

## Goal

<!-- One or two sentences: what will be true when this plan is complete. -->

## Approach

<!-- How the change will be built and why this way. Name the existing code it builds on, with paths. Mention the alternative that was rejected and the reason. -->

## Files to touch

<!-- Exact paths. Mark each as create, modify or delete. Anything outside this list is out of scope unless the plan is updated. -->

| Path | Change | Purpose |
| --- | --- | --- |
| <!-- src/... --> | modify | <!-- ... --> |
| <!-- tests/... --> | create | <!-- ... --> |

## Tasks

<!-- In order. The tree builds and passes after each task. Each task traces to a requirement or acceptance criterion in the spec. -->

- [ ] **Task 1: <name>** (spec: <!-- AC1 -->)
  - Test first: <!-- the test to write, its file, and the failure expected before the implementation exists -->
  - Implement: <!-- the change, with paths -->
  - Verify: `<!-- command -->` -> <!-- expected result -->
- [ ] **Task 2: <name>** (spec: <!-- AC2 -->)
  - Test first: <!-- ... -->
  - Implement: <!-- ... -->
  - Verify: `<!-- command -->` -> <!-- expected result -->
- [ ] **Task 3: Documentation**
  - Update: <!-- doc comments, guides, changelog, ADR; with paths -->
  - Verify: `make docs-check` -> passes

## Verification

<!-- How the whole change is shown to work once all tasks are done. -->

- [ ] `make verify` passes
- [ ] `make test-functional` passes <!-- when behaviour visible to users changed, and for tier 2 -->
- [ ] Each acceptance criterion demonstrated: <!-- AC1: how; AC2: how -->
- [ ] Independent review run for the tier (`/review-change`; `/security-check` for tier 2)

## Rollback

<!-- How to undo the change after it is merged or released: revert the commit, a reverse migration, a feature flag. State anything that cannot be undone and how that risk is handled. -->

## Progress log

<!-- One line per completed step, newest last: date, what was done, commit, verification result. A new session resumes from here. -->

- YYYY-MM-DD: <!-- Task 1 done, commit abc1234, `make test` passes (42 tests) -->

## Decision log

<!-- Choices made during implementation: the decision, the reason, what was rejected. Promote lasting decisions to an ADR. -->

- YYYY-MM-DD: <!-- decision; reason; alternative rejected -->

## Surprises and discoveries

<!-- What the plan assumed that turned out wrong, and anything learned about the codebase that the next person should know. Feeds the learning loop. -->

- <!-- ... -->
