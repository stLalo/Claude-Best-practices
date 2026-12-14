# Context management

An agent's context window is its working memory, and it degrades as it fills:
early instructions get less weight, stale tool output gets mistaken for current
state, and exact values are the first thing a summary loses. Keep the context
small, keep it correct, and keep anything that must survive in a file.

## Progressive disclosure

Load knowledge at the moment it is needed, in this order:

| Layer | Loaded | Holds |
| --- | --- | --- |
| [AGENTS.md](../../AGENTS.md) | Every session | The map: commands, boundaries, where everything else is |
| `.claude/rules/*.md` | When a file matching the rule's `paths:` is read or edited | Conventions for that kind of file |
| `.claude/skills/*/SKILL.md` | When a skill is invoked; only its description is loaded before that | Procedures |
| `docs/` | When an agent opens a page, starting from [index.md](../index.md) | Rationale, standards, guides, decisions |

Consequences for authors:

- Put a line in `AGENTS.md` only if every session needs it. Everything else
  goes one layer down.
- Read the one document that covers the task; do not read `docs/` wholesale.
- Link instead of quoting, so a fact is loaded once.

## Keep searches out of the main context

A broad search ("where is this handled?", "which modules call that?") reads
many files to produce a short answer. Run it in a separate context and keep
only the answer:

- Use `/explore-codebase` or the Explore subagent for sweeps across the tree.
- Ask for conclusions with file paths and line numbers, not file contents.
- Search directly, without delegating, when you already know the file or the
  symbol.

## Compact, clear, resume

| Action | When | Notes |
| --- | --- | --- |
| `/compact` | At a natural boundary: a task finished, a plan step committed, before a new phase | Compact before the window is nearly full; a summary made under pressure is worse |
| `/clear` | Between unrelated tasks | Old context steers the new task in ways nobody intended |
| `claude --resume` | To continue an earlier session | Files may have changed since; check `git status` and `git log -5` first |
| Fork the session | To try an approach without losing the current state | Useful for a spike that may be thrown away |

The PreCompact hook (`.claude/hooks/pre-compact.sh`) adds instructions to every
compaction. It asks the summary to keep these verbatim:

- the acceptance criteria and every constraint the user stated
- the path of the active plan and which steps are done
- every file path created or modified, and the branch name
- exact names of failing tests and exact text of unresolved errors
- decisions and their reasons, including rejected approaches
- numbers, versions, identifiers and commands established as correct

After a compaction, the SessionStart hook reminds the agent that exact values
live in the plan and the handoff note. Re-read them before continuing.

## Write state to files

Assume the context will be lost. Anything the work depends on goes into a
file while it is still exact:

| State | Where |
| --- | --- |
| Tasks done and remaining; decisions and why | The plan's progress log and decision log in `docs/plans/active/` |
| Exact values: paths, error text, commands that worked, versions | The plan, next to the task they belong to |
| Where a session stopped and what to do next | `.claude/scratch/HANDOFF.md`, written by `/handoff` |
| Work-item status for a long fan-out | A manifest in `.claude/scratch/` |
| Finished, verified work | A commit |

`.claude/scratch/` is ignored by git and is local to one machine. The plan is
committed and is the durable record. At session start,
`.claude/hooks/session-start.sh` lists the active plans and prints the handoff
note, so the next session begins with both.

## Avoid stale and noisy context

- Re-read a file before editing it if other work may have changed it; an old
  read is not the file.
- Re-run a command instead of trusting output from much earlier in the
  session.
- Limit output at the source: run one test instead of the suite while
  iterating, and read the tail of a long log, not the whole log.
- When a fix attempt fails, say what was learned and discard the rest. Three
  failed attempts on the same failure means stop and escalate
  ([escalation-and-handoff.md](escalation-and-handoff.md)).

## Long sessions

- Commit at each verified step. A checkpoint commit is cheap to squash and
  makes every later mistake recoverable.
- Update the plan's progress log at the same moment as the commit.
- Write a handoff note before stopping with work unfinished.
- Prefer several focused sessions over one long one: plan in one, implement in
  another, review in a fresh one. The review session must be fresh
  ([review-policy.md](review-policy.md)).

See [orchestration.md](orchestration.md) for how subagents keep their own
contexts small.
