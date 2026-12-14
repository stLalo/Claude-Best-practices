# Runbooks

A runbook is the procedure for a situation that recurs or that must be
handled correctly under pressure: what you see, how to confirm the cause,
what to do, and how to stop it happening again. Guides explain how things
work; runbooks say what to do when they do not.

Agents follow runbooks the same way people do. A runbook that is wrong sends
both in the wrong direction, so every command in one must have been run.

## Index

| Runbook | Use it when |
|---------|-------------|
| [A hook blocked an action](hook-blocked.md) | A hook denied a tool call, asked for approval, rejected an edit, or stopped an agent from finishing |
| [Agent incident](agent-incident.md) | An agent did something it should not have: exposed a secret, ran a destructive command, pushed unwanted changes, ran away on cost, followed injected instructions, or weakened a guardrail |

<!-- ADOPT: add the operational runbooks of your system here (deploy and
rollback, restore from backup, rotate a credential, respond to an alert). -->

## Writing a runbook

Write one when the same question has been answered twice, after an incident,
or when a procedure is risky enough that nobody should improvise it. One
situation per file, named for the situation (`database-restore.md`, not
`misc-ops.md`), linked from the index above.

```markdown
# Runbook: <the situation, in the words someone would search for>

One or two sentences: when this applies, and the single most important rule.

## Symptoms

What you observe: exact error text, alerts, behaviour. Copy messages verbatim
so they can be found by search.

## Diagnosis

Numbered steps to confirm the cause and rule out the look-alikes. Each step
has the command to run and what its output means.

## Resolution

Numbered steps. Commands in code blocks that can be pasted unchanged. Mark
every step that is irreversible or visible outside the repository, and say
who may take it.

## Verification

How to confirm the situation is resolved.

## Prevention

What changes so this does not recur: a test, a hook, a rule, a check, a
document. Link the issue or pull request.
```

## Rules

- Lead with the action. Background goes in a guide, and the runbook links to
  it.
- Verify every command by running it. Note the date and the environment when
  a step could not be exercised for real.
- Say who decides. Steps that are irreversible, cost money or affect systems
  outside the repository name the human role that approves them; an agent
  stops there and asks
  ([escalation and handoff](../workflow/escalation-and-handoff.md)).
- Keep secrets out. Name the secret store and the variable, never the value.
- Update the runbook in the same pull request as the change that alters the
  procedure, and after every use that showed a gap
  ([documentation standard](../standards/documentation.md)).
