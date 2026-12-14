---
name: implement-plan
description: Executes an approved implementation plan task by task, test first, verifying and recording progress after each task. Use when a plan exists in docs/plans/active and the human has approved it, or to resume a partly completed plan.
argument-hint: "<path to plan in docs/plans/active/>"
---

# Implement a plan

Plan: $ARGUMENTS (if empty, list `docs/plans/active/` and ask which one).

## Before starting

1. Read the whole plan and its spec. Check the decision log shows human
   approval for tier 1 or tier 2 work; if not, stop and ask for it.
2. Read the progress log to find the first unfinished task.
3. Confirm the starting point is clean: `git status --short` shows nothing
   unexpected, and `make verify-fast` passes. If it fails before you change
   anything, report that first.
4. Work on a feature branch, never on a protected branch.

## For each task

1. Read the task and the files it names. If the plan no longer matches the
   code, stop and record the discrepancy under "Surprises and discoveries";
   small corrections you may make and note, design changes go back to the
   human.
2. Write the test first and run it. See it fail for the expected reason.
3. Implement the minimum that makes it pass. Refactor with the tests green.
4. Run the task's verification command and compare with the expected result
   in the plan. Then run `make verify-fast`.
5. Tick the task's checkbox and add a dated line to the progress log: what
   was done, the verification command and its result.
6. Commit the task on its own, with a message that says what changed and why.

For plans with several independent tasks, use `/orchestrate`: each task goes
to a fresh `implementer` agent, and each result is checked before the next
task starts.

## When something goes wrong

- A test you did not expect to fail: use `/diagnose-failure` before changing
  anything else.
- Three attempts at the same failure without progress: stop, record what you
  tried in the progress log, and ask the human.
- A hook blocks an action: read its message and follow it. See
  `docs/runbooks/hook-blocked.md`.

## Finishing

1. Run `/verify-change`.
2. Have the work checked with fresh context: `/review-change`.
3. Run `/update-docs` for behaviour, interface or setup changes.
4. Move the plan to `docs/plans/completed/` and note the outcome in its
   progress log.
5. Hand over with `/open-pr` when the human asks for the pull request.
