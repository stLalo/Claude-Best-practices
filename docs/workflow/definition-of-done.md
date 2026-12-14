# Definition of done

A change is done when every applicable item below is true and you can show the
evidence. "It should work" is not evidence; the command and its output are.

The stop gate (`.claude/hooks/stop-gate.sh`) enforces the automated part: an
agent cannot finish a session that changed the working tree while
`make verify-fast` fails. The rest of this list is checked by
`acceptance-verifier`, `code-reviewer` and the human approver.

## Checklist

### Requirements

- [ ] Every acceptance criterion in the spec is met, and each was demonstrated
      by a test or by running the system. Tier 0 changes have no spec; the
      request itself is the criterion.
- [ ] Nothing outside the agreed scope was changed.

### Tests

- [ ] Tests for the changed behaviour were written first and seen to fail for
      the expected reason.
- [ ] The edge cases the change touches are covered: empty, boundary,
      malformed input and the error path.
- [ ] No test was skipped, deleted or loosened to get a green run. If a test
      had to change because the requirement changed, the commit says why.

### Verification

- [ ] `make verify` passes. Quote the final lines of the output; do not report
      a result you did not see.
- [ ] `make test-functional` passes when behaviour visible to a user or client
      changed, and for every tier 2 change.
- [ ] A step reported as `SKIP` by the command contract is mentioned, because
      a skipped check verified nothing.

### Documentation

- [ ] Doc comments on changed exported symbols describe the new behaviour.
- [ ] Guides, runbooks and reference pages that mention the changed behaviour
      are updated in this change (`/update-docs`).
- [ ] An ADR exists for any architectural decision made
      ([adr/README.md](../adr/README.md)).
- [ ] `CHANGELOG.md` has an entry when users or operators would notice the
      change. <!-- ADOPT: state your changelog policy. -->

### Hygiene

- [ ] No secrets, tokens or personal data in code, tests, fixtures or logs.
- [ ] No placeholder comments, commented-out code or change narration
      ([code-comments.md](../standards/code-comments.md)).
- [ ] No stray debug output, temporary files or unrelated formatting changes.
- [ ] Every new TODO carries an issue reference.

### Plan and review

- [ ] The plan's progress log is current. When all tasks are complete the plan
      is moved from `docs/plans/active/` to `docs/plans/completed/`.
- [ ] Independent review ran for the change's tier, and no `blocker` or `major`
      finding is open ([review-policy.md](review-policy.md)).
- [ ] The pull request description is complete, following
      `.github/pull_request_template.md`: what changed, why, the risk tier,
      how it was verified, and how to roll back.

### Honesty

- [ ] Remaining risks, known limitations and anything not verified are stated
      plainly in the pull request. An unverified item that is disclosed is
      acceptable; one that is hidden is a defect.

## What applies per tier

| Section | Tier 0 | Tier 1 | Tier 2 |
| --- | --- | --- | --- |
| Requirements | Request met | Spec criteria | Spec criteria |
| Tests | When code changes | Required | Required, including failure paths |
| `make verify` | Required | Required | Required |
| `make test-functional` | Not required | When user-visible | Required |
| Documentation | The change itself | Required | Required, ADR when architectural |
| Plan and review | Automated review | Plan and two-stage review | Plan, three-stage review, code owner |

Tiers are defined in [risk-tiers.md](risk-tiers.md).

## How the stop gate behaves

- It runs `make verify-fast` (format check, lint, type check, unit tests) only
  when the working tree differs from the last state that passed, so sessions
  that only read or answer questions are never blocked.
- On failure it blocks the stop and shows the last lines of the log. Fix the
  cause. If the failure is unrelated to your change, stop and report it with
  the evidence instead of working around it.
- After three consecutive blocked attempts it lets the session stop and shows
  the failure to the human, so a problem the agent cannot fix does not loop.
- `make verify-fast` is the fast subset. `make verify` adds the agent
  configuration and documentation checks and is what CI runs; run it yourself
  before opening the pull request.

## Reporting completion

State, in this order: what was done, the verification commands with their
results, what was not verified and why, and any follow-up that is needed. See
[escalation-and-handoff.md](escalation-and-handoff.md) when the work stops
before it is done.
