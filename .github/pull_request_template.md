## What and why

<!-- What this change does and the problem it solves. Link the issue, and the
spec and plan when there are any. -->

Closes #

- Spec:
- Plan:

## Risk tier

<!-- See docs/workflow/risk-tiers.md. When in doubt, pick the higher tier. -->

- [ ] Tier 0 - docs, comments, typos, test-only
- [ ] Tier 1 - feature or fix in ordinary code
- [ ] Tier 2 - authentication, authorisation, cryptography, payments, personal
      data, migrations, infrastructure or CI, agent configuration,
      dependencies, public interfaces

Why this tier:

## How it was verified

<!-- The commands that were run and what they actually printed. Evidence, not
intent: "make verify -> 214 passed, 0 failed", not "tests should pass". -->

| Check | Command | Result |
|-------|---------|--------|
| Full gate | `make verify` | |
| Functional tests | `make test-functional` | |
| Independent review | `/review-change` | |
| Security review (tier 2) | `/security-check` | |

## Not verified

<!-- What could not be checked, what is assumed, and known gaps. Write "Nothing"
only if that is true. -->

## Rollback

<!-- Tier 2: how to undo this change safely, including data and migrations. -->

## Checklist

- [ ] Tests were written first and fail without the change
- [ ] Docs, doc comments and examples are updated in this pull request
- [ ] No secrets, debug output, placeholder comments or commented-out code
- [ ] An ADR records any decision that is costly to reverse
- [ ] Changes to agent configuration were regenerated (`make sync-agent-config`)
- [ ] The plan's progress log is up to date, or the plan is in `docs/plans/completed/`

## Notes for the reviewer

<!-- Where to look first, trade-offs made, and questions you want answered. -->
