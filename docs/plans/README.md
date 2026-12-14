# Plans

An execution plan says **how** an approved spec will be built: the tasks in
order, the test to write first for each, the command that proves each is
done, and how to roll back. It is also the durable record of progress, because
an agent's context does not survive a compaction or a new session
([context-management.md](../workflow/context-management.md)).

## Where plans live

| Path | Contents |
| --- | --- |
| `docs/plans/active/YYYY-MM-DD-<slug>.md` | Plans being worked on |
| `docs/plans/completed/YYYY-MM-DD-<slug>.md` | Finished plans, kept as a record |
| [template.md](template.md) | The template |

The date and slug match the spec's
([specs/README.md](../specs/README.md)). See
[active/README.md](active/README.md) and
[completed/README.md](completed/README.md).

## When a plan is required

Tier 1 and tier 2 changes need one. Tier 0 changes do not
([risk-tiers.md](../workflow/risk-tiers.md)).

## Lifecycle

1. **Create.** After the spec is approved, `/plan-change` has `architect`
   write the plan from the template, grounded in the code as it is today.
2. **Approve.** A human approves the plan, and any ADR it relies on, before
   implementation starts. This is a human gate
   ([adlc.md](../workflow/adlc.md)).
3. **Execute.** `/implement-plan` works through the tasks in order: write the
   test, watch it fail, implement, run the task's verification command, commit,
   tick the task, add a line to the progress log.
4. **Adapt.** When the code turns out different from what the plan assumed,
   record it under "Surprises and discoveries" and the decision under
   "Decision log". If the approach itself changes, stop and ask for approval
   again.
5. **Complete.** When every task is ticked and the
   [definition of done](../workflow/definition-of-done.md) is met, move the
   file to `docs/plans/completed/` in the same pull request.

## A plan is a living document

Unlike a spec or an ADR, a plan is edited continuously while it is active:

- **Progress log:** one dated line per completed step, with the commit and
  the verification result. A new session reads this to know where to resume.
- **Decision log:** each choice made during implementation and why, including
  options rejected. Decisions that constrain future work beyond this change
  become ADRs ([adr/README.md](../adr/README.md)).
- **Surprises and discoveries:** what the plan got wrong about the codebase.
  These feed the [learning loop](../workflow/learning-loop.md).

Write exact values into the plan: full paths, test names, error text, the
command that worked. The plan is what remains when the context is gone.

## What makes a plan executable

- Each task is small enough to finish and verify in one sitting, and touches
  a stated set of files.
- Each task names the test to write first and the command that proves the
  task is done, with the expected result.
- Tasks are ordered so the tree builds and passes after each one.
- The plan can be handed to an agent with no other context and still be
  carried out. If it cannot, it is not finished.
- It links the spec; every task traces to a requirement.

## How sessions find the plan

At the start of every session, `.claude/hooks/session-start.sh` lists the
files in `docs/plans/active/` (other than `README.md`) in the agent's context,
so a resumed or new session knows there is work in progress and where its
state is recorded. After a compaction the same hook reminds the agent to
re-read the plan before continuing.

Keep `docs/plans/active/` to work that is really in progress. A stale plan
there misleads every session; move it to `completed/` or delete it.

## Parallel work

When `/orchestrate` runs tasks in parallel, each task still has exactly one
owner, and the coordinator updates the progress log after verifying each
result ([orchestration.md](../workflow/orchestration.md)).
