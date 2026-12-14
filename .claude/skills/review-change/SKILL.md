---
name: review-change
description: Runs an independent, multi-agent review of the current branch or a given diff before a pull request - spec compliance, code quality and (when relevant) security - then validates each finding. Use after implementing a change and before opening a pull request or marking one ready, or when asked to review local changes.
argument-hint: "[base ref, default: the default branch]"
---

# Review a change before it leaves the machine

Policy: `docs/workflow/review-policy.md`. Checklist shared with every
reviewer, human or agent: `REVIEW.md`. For a posted pull request, the
platform's review features apply the same `REVIEW.md`.

## 1. Establish the scope

```bash
git fetch origin
git merge-base HEAD origin/HEAD
git diff --stat <base>...HEAD
```

Use `$ARGUMENTS` as the base ref when given. Find the spec or plan for the
change (`docs/plans/active/`, the issue) and determine the risk tier.

## 2. Dispatch reviewers with fresh context

Start these in parallel. Give each the base and head refs, the spec or plan
path, and nothing about your own opinion of the code:

1. `acceptance-verifier`: does the change meet every requirement and
   acceptance criterion, with evidence?
2. `code-reviewer`: correctness, tests, design, comments and docs.
3. `security-reviewer`: for tier 2 changes, and whenever the diff touches
   authentication, authorisation, input handling, cryptography, file or
   network access, dependencies, CI workflows, hooks, MCP configuration or
   agent instructions.

For a large diff (more than about ten files or 400 changed lines), split the
files into groups, run one `code-reviewer` per group, then one more pass
that reads only the interfaces between the groups.

## 3. Validate the findings

For each finding, open the cited code and confirm the problem is real and
reachable. Remove duplicates and anything you cannot substantiate. Keep the
severity definitions from `REVIEW.md`; do not inflate or deflate them.

## 4. Act on them

- `blocker` and `major` (and security `critical` and `high`): fix before the
  pull request. Verify a finding against the code before changing anything;
  when a finding is wrong, say why with evidence instead of complying.
- `minor`: fix when cheap, otherwise list in the pull request.
- After fixes, run `make verify`, then re-run the reviewer that raised the
  blocking finding to confirm it is resolved.
- Security findings at `critical` or `high`, and any disagreement you cannot
  settle with evidence, go to a human.

## Report

```
Scope: <base>...HEAD, n files, tier t
Acceptance: ACCEPT | REJECT (unmet criteria)
Code review: n blocker, n major, n minor (fixed: ..., open: ...)
Security: PASS | FAIL | not required (why)
Gate after fixes: make verify -> PASS | FAIL
Open items for the human: ...
```
