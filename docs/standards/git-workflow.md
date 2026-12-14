# Git workflow

How branches, commits and pull requests work here, for people and agents. The
parts marked as enforced are checked by the policy hooks; the rest are
conventions that reviewers apply.

## Branches

Work happens on a short-lived branch and reaches the default branch through a
pull request.

| Prefix | Use |
| --- | --- |
| `feat/` | New behaviour |
| `fix/` | Bug fix |
| `docs/` | Documentation only |
| `chore/` | Tooling, dependencies, maintenance |
| `claude/` | Branches created by Claude Code sessions |
| `copilot/` | Branches created by the GitHub Copilot cloud agent |

Name the branch for the topic: `fix/refund-double-payout`. One branch, one
purpose.

**Enforced:** the command policy (`.claude/hooks/policy/command-policy.sh`)
denies a push that names `main`, `master`, `trunk`, `production` or `release`
as its target, and a bare `git push` while one of those branches is checked
out. Protect the same branches in the repository settings as well; the hook is
a guardrail on the agent's machine, not the server-side control.

## Commits

- Make small, focused commits. Each one builds and passes the tests, so any
  commit can be reverted or bisected.
- Commit at every verified step. Checkpoint commits make later mistakes
  recoverable.
- Stage files deliberately. Do not commit generated output, local settings,
  scratch files or anything under `.claude/scratch/`.
- Never commit secrets. If one is committed, treat it as leaked: rotate it and
  follow [agent-incident.md](../runbooks/agent-incident.md). Removing it from
  history does not make it safe.

### Message format

Use Conventional Commits:

```
<type>(<optional scope>): <summary in the imperative, under about 72 characters>

<body: why the change was needed and what it does that is not obvious from
the diff. Wrap at 72 columns.>

<footers: Refs: #123, BREAKING CHANGE: ..., Co-Authored-By: ...>
```

Types: `feat`, `fix`, `docs`, `test`, `refactor`, `perf`, `build`, `ci`,
`chore`, `revert`.

Example:

```
fix(refunds): reject refunds above the remaining balance

A second refund request for the same order paid out the full total again
because only the order total was checked. Compare against the amount not
yet refunded.

Refs: #482
```

The body explains why. The history of the change belongs here, not in code
comments ([code-comments.md](code-comments.md)).

### Attribution

Authorship and tool attribution live in git metadata: the author field and
commit trailers such as `Co-Authored-By`. Keep them out of source comments and
documentation. <!-- ADOPT: state your policy on attribution trailers for agent-authored commits. -->

## Hooks and checks

**Enforced:** `--no-verify` is denied on `git commit`, `push`, `merge`,
`rebase` and `am`. When a check fails, read the failure and fix the cause. If
the check itself is wrong, say so and stop
([escalation-and-handoff.md](../workflow/escalation-and-handoff.md)).

## History

| Command | Policy result | Reason |
| --- | --- | --- |
| `git push --force`, `-f`, or a `+ref` refspec | Denied | Can destroy other people's commits |
| `git push --force-with-lease` | Asks a human | Acceptable only on a branch that is yours alone |
| `git reset --hard`, `git clean -f`, `git checkout -- .`, `git restore .` | Asks a human | Discards uncommitted work |
| `git stash drop`, `git stash clear`, `git branch -D` | Asks a human | Deletes work that may not exist elsewhere |
| `git filter-branch`, `git filter-repo` | Asks a human | Rewrites history |

When a push is rejected because the remote branch moved, fetch and merge (or
rebase a branch that is yours alone), then push normally. Do not force it.

<!-- ADOPT: state the merge strategy (squash, rebase or merge commit), whether branches must be up to date before merging, and whether linear history is required. -->

## Pull requests

- Open the pull request as a **draft** as soon as there is something to show.
  Mark it ready when the [definition of done](../workflow/definition-of-done.md)
  is met.
- Aim for under about 400 changed lines, excluding generated files and
  lockfiles. Larger changes are split along the plan's tasks; reviewers miss
  more in a large diff.
- Fill in `.github/pull_request_template.md`: what and why, the risk tier, how
  it was verified, what was not verified, and how to roll back.
- One purpose per pull request. Unrelated fixes get their own.
- Link the issue, the spec and the plan.
- Respond to every review finding: fix it, or reply with evidence
  ([review-policy.md](../workflow/review-policy.md)).

## Agents never merge

Agents open and update pull requests. A human approves and merges.

**Enforced:** `gh pr merge`, `gh release create` and `gh workflow run` return
`ask` from the command policy and are listed under `ask` in
`.claude/settings.json`, so a human sees each one. Required reviews and status
checks on the protected branch are the server-side control.
<!-- ADOPT: configure branch protection or rulesets: required approvals, required status checks, code-owner review. -->

## Parallel work

Agents working in parallel each use their own git worktree and branch, so one
agent's uncommitted changes never appear in another's working tree. See
[orchestration.md](../workflow/orchestration.md).

## Summary of what the hooks enforce

| Action | Result |
| --- | --- |
| Push to a protected branch | Denied |
| Force push | Denied (`--force-with-lease` asks) |
| `--no-verify` | Denied |
| Shell writes into `.git/` | Denied |
| Destructive local git commands | Ask |
| Merge, release, workflow dispatch through `gh` | Ask |

Details and the exact patterns: [hooks.md](../reference/hooks.md).
