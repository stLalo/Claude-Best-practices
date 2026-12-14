# Orchestration

How one agent session (the coordinator) splits work across subagents and keeps
the result correct. The `/orchestrate` skill applies this page; the agents it
can delegate to are listed in [agent-catalog.md](agent-catalog.md).

## Delegate or stay single-agent

Stay in one session when the task is a handful of tool calls, touches a few
files, or each step depends on the previous one's details. Delegation costs a
hand-off in each direction, and detail is lost at both.

Delegate when one of these is true:

| Situation | Pattern |
| --- | --- |
| Answering needs a sweep of many files and only the conclusion matters | One read-only explorer (`/explore-codebase`) |
| Several pieces of work share no files and no state | Parallel fan-out, one subagent per piece |
| The work needs a judgement that must not be anchored on yours | Independent reviewer (`code-reviewer`, `security-reviewer`, `acceptance-verifier`) |
| A role needs different tools or write scope | The matching subagent (`docs-writer` writes only documentation) |

## Pass context explicitly

A subagent starts with an empty context. It knows only what the brief says,
plus the instruction files every session loads. Give it:

- the goal and why it matters
- the exact files or directories to read and to change
- constraints (what must not change, which tier, which rules apply)
- what has already been ruled out, so it does not repeat the search
- the output format you need back

### Brief template

```
Goal: <one sentence; the outcome, not the activity>
Context: <spec or plan path; the decision already made; why this matters>
Scope: read <paths>; change only <paths>
Constraints: <must not change X; follow rule Y; tier N>
Already ruled out: <what was tried or checked, with the result>
Done when: <verification command and the expected result>
Return: <format, e.g. "files changed, commands run with output,
         anything unverified, open questions">
```

If you cannot fill in "Done when", the task is not understood well enough to
hand off.

## Patterns

**Parallel fan-out.** Send independent briefs in one message so they run
concurrently. Cap it at five parallel agents: beyond that the coordinator
cannot verify the results carefully, and the cost arrives in a burst.

**Worktree isolation.** Parallel agents that write code each work in their own
git worktree and branch (`isolation: worktree` in the agent definition, or
`git worktree add`). Two writers in one working tree overwrite each other and
confuse the stop gate's fingerprint. Parallel readers need no isolation.

**Sequential pipeline.** When step B needs step A's output, run them in order
and pass A's result into B's brief: `architect` produces the plan,
`implementer` executes a task, `acceptance-verifier` checks it, `code-reviewer`
reviews it.

**Independent review.** The reviewer is a fresh instance that receives the
diff and the requirements, never the author's explanation of why the change is
right. See [review-policy.md](review-policy.md).

**Per-file and cross-file passes.** For a large diff, run one review pass per
file or module, then one integration pass over the whole change that looks
only at what the per-file passes cannot see: interfaces, call sites, data flow
and duplicated logic.

## Results and errors

Require structured results. A subagent reports what it changed, the commands
it ran with their output, and what it did not verify.

Require structured errors. A failed subagent reports what failed, what it
tried, and any partial result. An empty or vague answer is treated as a
failure, not as "nothing found": ask again with a narrower brief or do the
step yourself.

The coordinator verifies every claim before relying on it:

- "Tests pass": run the command and read the output.
- "Changed only these files": compare with `git diff --stat`.
- "No other callers": spot-check with a search.

A subagent's report describes what it believes it did. The diff and the test
output are the evidence.

## State for long tasks

Context does not survive compaction or a new session, so long work is tracked
in files:

- The plan in `docs/plans/active/` holds the task list, progress log and
  decision log. It is the durable record.
- `.claude/scratch/` (ignored by git) holds working files: a manifest of work
  items with their status, intermediate findings, and `HANDOFF.md`.
- A manifest is a list with one line per item (`pending`, `in progress`,
  `done`, `failed: reason`), so a resumed session can continue without
  redoing finished items.

See [context-management.md](context-management.md).

## Limits

- Keep nesting shallow: coordinator, subagent, and at most one further level.
  Deeper trees lose the requirements on the way down.
- At most five agents in parallel.
- One writer per working tree.
- Subagents do not approve gates. Human gates in [adlc.md](adlc.md) stay with
  the human.

## Extension: agent teams

Claude Code's agent teams (several sessions that message each other) are
experimental and are not enabled by this template. To try them, set
`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1` in your own environment, not in the
committed settings. The patterns above still apply: explicit briefs, isolated
worktrees for writers, and coordinator verification. Completion hooks for
team tasks are deliberately not configured, because blocking a task while its
test is still failing would break the test-first loop.
