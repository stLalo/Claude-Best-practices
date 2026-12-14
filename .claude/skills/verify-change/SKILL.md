---
name: verify-change
description: Runs the full definition-of-done gate on the current change and reports evidence for each item. Use before saying work is complete, before committing a finished task, before opening or updating a pull request, and whenever asked whether a change is ready.
allowed-tools: Bash(make *), Bash(git status *), Bash(git diff *), Bash(git log *), Read, Grep, Glob
---

# Verify the change

"Done" is a claim about evidence. This skill gathers it. The checklist it
implements is `docs/workflow/definition-of-done.md`.

## Steps

1. See what changed:

   ```bash
   git status --short
   git diff --stat
   ```

2. Run the full gate and read all of its output:

   ```bash
   make verify
   ```

   This runs format check, lint, type check, unit tests, agent-configuration
   validation and the docs check.

3. If the change alters behaviour a user or client can observe, also run:

   ```bash
   make test-functional
   ```

4. Read your own diff (`git diff`, plus untracked files) as a reviewer would
   and check for:
   - leftover debug output, temporary files and commented-out code
   - placeholder or change-narrating comments
   - changed behaviour with no test, and tests that cannot fail
   - exported symbols without doc comments
   - docs, examples or configuration samples the change made wrong
   - anything outside the task's scope

5. Check each acceptance criterion from the spec, plan or issue against the
   code and a test. If any is unmet, the change is not done.

6. Update the plan's progress log if there is an active plan.

## Rules

- Report only commands you ran in this step and their real results. A run
  from earlier in the session does not count after further edits.
- `SKIP: nothing to run` is not a pass. Name the tasks that were skipped.
- If a gate fails, fix the cause and run the whole gate again. Do not
  disable the check, and do not use any flag that bypasses hooks.

## Report

```
Gate: make verify -> PASS | FAIL (summary line)
Functional: make test-functional -> PASS | FAIL | not applicable (why)
Acceptance criteria: n of m met (list any unmet)
Self-review: findings fixed / none
Not verified: what could not be checked, and why
Ready: yes | no
```
