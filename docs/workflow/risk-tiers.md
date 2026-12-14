# Risk tiers

Classify every change before starting. The tier decides which documents,
reviews and approvals the change needs. When two tiers fit, choose the higher
one; lowering a tier is a human decision recorded in the pull request.

## The tiers

### Tier 0: trivial

Documentation-only changes, comments, typo fixes, and added tests that change
no production code.

- Track: fast track. No spec, no plan.
- Review: automated review by `code-reviewer`, then one human approval.

### Tier 1: standard

A feature or bug fix in code that is not listed under tier 2.

- Track: full track with a short spec and a plan.
- Review: `acceptance-verifier` against the spec, then `code-reviewer`; one
  human approval.

### Tier 2: high-risk

Any change that touches one of these areas, however small the diff:

- authentication or authorisation
- cryptography, key handling or secrets management
- payments or anything that moves money
- personal data: collection, storage, retention, export or logging
- database migrations and schema changes
- infrastructure, deployment configuration and CI workflows
- agent governance files (`.claude/settings.json`, `.claude/hooks/`,
  `.github/workflows/`, `.github/hooks/`, `.github/CODEOWNERS`, `.mcp.json`,
  `scripts/agent-config/`)
- a new or upgraded third-party dependency
- a change to a public API or another published contract

<!-- ADOPT: add the areas that are high-risk in your product, for example a billing module or a regulated data path, and list their directories. -->

- Track: full track with spec and plan, plus an ADR when the change is an
  architectural decision.
- Review: `acceptance-verifier`, `code-reviewer` and `security-reviewer`;
  approval by the code owner of the affected path.
- Release: a human approves the release separately from the merge.

## Required artifacts and reviews

| Requirement | Tier 0 | Tier 1 | Tier 2 |
| --- | --- | --- | --- |
| Spec in `docs/specs/` | No | Yes, short | Yes |
| Plan in `docs/plans/active/` | No | Yes | Yes, with rollback |
| ADR in `docs/adr/` | No | When architectural | When architectural |
| Tests written first | When code changes | Yes | Yes, including the failure paths |
| `make verify` green | Yes | Yes | Yes |
| `make test-functional` | No | When user-visible behaviour changes | Yes |
| `acceptance-verifier` | No | Yes | Yes |
| `code-reviewer` | Yes | Yes | Yes |
| `security-reviewer` (`/security-check`) | No | When the diff is security-relevant | Yes |
| Human approval to merge | One | One | Code owner of the path |
| Human gate before release | No | Per release process | Yes |

## How to classify

1. List the files the change will touch. If any path or topic appears in the
   tier 2 list, the change is tier 2.
2. Otherwise, if production code changes, it is tier 1.
3. Otherwise it is tier 0.
4. Re-classify when the scope grows. A tier 0 documentation fix that turns out
   to need a code change becomes tier 1 at that moment; write the spec then.

Examples:

| Change | Tier | Reason |
| --- | --- | --- |
| Fix a broken link in a guide | 0 | Documentation only |
| Add a missing unit test for existing behaviour | 0 | No production code changes |
| Add pagination to a list endpoint | 1, or 2 if the endpoint is public | Behaviour change; public contracts are tier 2 |
| Rename a column | 2 | Database migration |
| Bump a library's major version | 2 | Dependency change |
| Add a new `ask` pattern to `command-policy.sh` | 2 | Governance file |
| Change a log message that includes a user's email | 2 | Personal data in logs |

## What the tooling does with the tier

The tier is a process label; the hooks do not read it. The areas in tier 2 are
nonetheless guarded independently:

- Edits to governance files return `ask` from
  `.claude/hooks/policy/path-policy.sh`, so a human sees them before they
  happen.
- `.claude/rules/database-migrations.md`, `secure-coding.md` and
  `ci-workflows.md` load when matching files are edited.
- `.github/CODEOWNERS` routes the pull request to the owner of the path.
- Publish, deploy and merge commands return `ask` from
  `.claude/hooks/policy/command-policy.sh`.

Record the tier in the spec's "Risk tier" field and in the pull request
description so reviewers can check that the right process was followed. See
[adlc.md](adlc.md) for the phases and [review-policy.md](review-policy.md) for
what each reviewer does.
