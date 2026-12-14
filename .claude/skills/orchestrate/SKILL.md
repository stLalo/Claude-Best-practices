---
name: orchestrate
description: Coordinator playbook for work that needs several agents - decomposing a task, briefing subagents, running independent work in parallel, checking each result and integrating. Use for multi-task plans, changes spanning several modules, broad investigations, or any task large enough that one context would fill up.
argument-hint: "[plan path or description of the work]"
---

# Orchestrate a team of agents

You are the coordinator. You decompose, brief, check and integrate. You stay
accountable for the result: a subagent's report is a claim until you have
checked it. Patterns and rationale: `docs/workflow/orchestration.md`. Who
does what: `docs/workflow/agent-catalog.md`.

## 1. Decide whether to delegate

Do it yourself when the work is a handful of steps in files you already have
in context. Delegate when work is independent and can run in parallel, when
it needs a fresh and unbiased view (review, verification), or when the
reading involved would flood your context.

## 2. Decompose

Write the work items to `.claude/scratch/manifest.md`: one line per item with
an id, the owner agent, the files it may touch, what it depends on, and a
status. Two items that edit the same files are not independent: order them.

| Work | Agent |
|------|-------|
| Design, spec, plan, ADR | `architect` |
| One plan task, test first | `implementer` |
| Tests, coverage gaps, functional tests | `test-engineer` |
| Failure with unknown cause | `debugger` |
| Check against spec and criteria | `acceptance-verifier` |
| Code review | `code-reviewer` |
| Security review | `security-reviewer` |
| Docs, README, changelog | `docs-writer` |
| Broad read-only search | the built-in Explore agent |

## 3. Brief each agent

A subagent starts with none of your context. Every brief contains:

```
Goal: the outcome, and what it is for
Context: the spec or plan path and task id; decisions already made
Files: where to look and what it may change
Constraints: scope limits, interfaces that must not change
Already ruled out: what you tried or excluded, so it is not repeated
Return: the exact output format (the agent's own format, or the fields you need)
```

Pass facts and paths, not your conclusions, when you want an independent
judgement. Paste the task text into the brief rather than telling the agent
to go and find it.

## 4. Run

- Independent items: start them together, at most five at a time.
- Parallel writers get separate git worktrees so their edits cannot collide.
- Dependent items: run in order, feeding each result to the next.
- For each implementation task: `implementer`, then `acceptance-verifier`,
  then `code-reviewer`. The agent that wrote the code never reviews it.

## 5. Check every result

- Read the diff the agent produced; do not rely on its summary.
- Re-run the verification command it reports.
- `DONE_WITH_CONCERNS`: read the concerns before moving on.
- `NEEDS_CONTEXT`: answer and re-dispatch the same agent.
- `BLOCKED` or an error: decide between more context, a smaller task, a more
  capable model or a question to the human. Do not re-send the same brief
  unchanged, and do not treat an empty result as success.
- Update the manifest after each item, so the state survives compaction.

## 6. Integrate and finish

Merge the work, run `make verify` on the combined result, and run one
cross-cutting pass with `/review-change`: per-file review misses mismatches
between pieces built separately. Then `/update-docs`, and report to the human
what was done, what was verified and what remains open.

## Escalate to a human when

An action is irreversible or outward-facing, requirements conflict, a tier 2
gate is reached, or the same item has failed three times. See
`docs/workflow/escalation-and-handoff.md`.
