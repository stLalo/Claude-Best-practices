# Escalation and handoff

When an agent must stop and ask a human, how to ask so the answer is quick,
and how to leave work so the next session can continue it.

## When to stop and ask

Stop and ask in these cases. In every other case, make a reasonable choice,
state it, and keep working.

| Situation | Why a human decides |
| --- | --- |
| An irreversible or outward-facing action: merge, release, deploy, publish, deleting remote resources, rewriting history, sending messages to people | It cannot be undone by reverting a commit |
| A requirement is ambiguous and the readings lead to different things being built | Guessing wrong wastes the whole implementation |
| A hook returned `ask` or `deny` and you believe it is wrong | The guardrail may be right; a human judges |
| Three fix attempts on the same failure did not resolve it | The approach or the understanding is wrong; more attempts repeat it |
| You found a security problem, a leaked secret or data you should not have seen | It needs handling outside the change |
| The change reaches a tier 2 gate, or its tier went up while working | Tier 2 needs approvals the agent cannot give ([risk-tiers.md](risk-tiers.md)) |
| The plan no longer fits what you found in the code | The approved approach changed; approval must be renewed |
| A failing check is unrelated to your change | Fixing it widens scope; hiding it is worse |

## How to ask

Make the question answerable in one reply:

```
Decision needed: <one sentence>
Why it matters: <what changes depending on the answer>
Options:
  A. <option> - <consequence>
  B. <option> - <consequence>
Recommendation: <A or B, and why>
Evidence: <file paths, command output, the spec line>
Meanwhile: <what I am continuing with that does not depend on the answer>
```

Give a recommendation every time. Keep working on anything that does not
depend on the answer.

## Never work around a gate

A blocked action is information, not an obstacle. These are never acceptable,
whatever the reason:

- passing `--no-verify`, or any flag that skips checks
- editing a hook, a policy script, the settings or a workflow so the action
  passes
- rewriting a command so the pattern no longer matches it
- setting `AGENT_STOP_GATE=off`; that switch is for humans
- skipping, deleting or loosening a test to get a green run
- moving the action into a script or subagent to avoid the check

If a gate is wrong, say so, show the evidence and stop. Fixing a faulty
guardrail is its own tier 2 change. See
[hook-blocked.md](../runbooks/hook-blocked.md) for what each message means.

## Handoff

Write a handoff note whenever a session ends with work unfinished, before a
long pause, and before handing work to another agent or person. Run
`/handoff`; it writes `.claude/scratch/HANDOFF.md`.

### Format

```markdown
# Handoff: <task>

## Goal
<what done looks like; link to the spec and plan>

## State
<branch name; which plan tasks are done, in progress, not started>

## Verified
<each claim with the command that proved it and the relevant output>

## Not verified
<what is believed but untested, and what would test it>

## Next step
<the single next action, specific enough to start immediately>

## Open questions
<decisions waiting on a human, with the options>

## Paths
<exact paths of files created or changed, the plan, logs worth reading>
```

Rules for the note:

- Write exact values: full paths, test names, error text, commands. A summary
  such as "the auth tests fail" forces the next session to rediscover it.
- Separate verified from believed. The next session will trust the note.
- Record dead ends: what was tried and why it did not work.
- Keep secrets and personal data out of it.

### What happens to it

`.claude/hooks/session-start.sh` prints the first part of
`.claude/scratch/HANDOFF.md` into the next session's context, together with
the list of active plans, so the session starts oriented. The note is local
and ignored by git: it does not travel to another machine or to a cloud
session.

Durable state therefore belongs in the plan. Update the plan's progress log
and decision log in `docs/plans/active/` and commit it; treat the handoff note
as the short-lived pointer that says where to look and what to do first.
Delete or overwrite the note when its work is finished, so a later session is
not misled by it.

## Handing work to a human

When a pull request is ready, the description is the handoff: what changed,
why, the tier, the verification evidence, what is not verified, and how to
roll back. See [definition-of-done.md](definition-of-done.md). If something
went wrong along the way (a mistaken command, a leaked value, a broken
branch), say so first and follow
[agent-incident.md](../runbooks/agent-incident.md).
