---
name: handoff
description: Writes a handoff note that lets a fresh session or another agent continue the work without this conversation. Use before ending a session with work unfinished, before clearing or compacting a long context, when blocked and waiting on a human, or when passing work to another agent.
argument-hint: "[what the next session should do first]"
---

# Hand off the work

Context does not survive a session. Files do. Format and rules:
`docs/workflow/escalation-and-handoff.md`.

## 1. Put durable state where it belongs

- Update the progress log, decision log and "Surprises and discoveries" in
  the active plan under `docs/plans/active/`. This is the durable record and
  it travels with the branch.
- Commit finished, verified work on the feature branch. Leave unfinished
  work uncommitted or in a clearly labelled work-in-progress commit, and say
  which.

## 2. Write the note

Write `.claude/scratch/HANDOFF.md` (local to this machine, not committed; the
session-start hook shows it to the next session):

```markdown
# Handoff - <date and time>

## Goal
What we are trying to achieve, and for whom. Link the issue, spec and plan.

## State
Branch, last commit, what is finished, what is in progress.

## Verified
Commands run and their actual results.

## Not verified
What is assumed or untested.

## Next step
The single next action, specific enough to start at once.
$ARGUMENTS

## Open questions
Decisions waiting on a human, with options and a recommendation.

## Exact references
Paths, test names, error text, identifiers and commands, copied verbatim.
```

## Rules

- Write facts you checked. Mark anything else as an assumption.
- Copy exact values; a paraphrased path or error message is useless.
- Keep secrets, tokens and personal data out of the note.
- If the work must continue on another machine or in a cloud session, the
  plan's progress log is the handoff; the local note will not be there.

## Report

Where the note is, what was committed, and the open questions for the human.
