@AGENTS.md

# Claude Code notes

The shared instructions above apply. This section holds only what is specific
to Claude Code.

- Project skills live in `.claude/skills/` and run as `/name`. Start with
  `/setup-local` in a fresh clone, `/plan-change` before non-trivial work and
  `/verify-change` before reporting completion. The full list is in
  `docs/workflow/agent-catalog.md`.
- Delegate to the subagents in `.claude/agents/` when work is independent,
  needs a fresh view (`code-reviewer`, `security-reviewer`,
  `acceptance-verifier`) or would flood this context. Use the built-in Explore
  agent, or `/explore-codebase`, for broad searches. Brief every subagent
  fully: it sees none of this conversation.
- Use plan mode for changes that span several files or involve a design
  choice; make small, well-understood changes directly.
- Hooks in `.claude/hooks/` enforce the boundaries: they deny secret access
  and destructive commands, ask before guardrail changes, format and lint
  after each edit, and stop the turn from ending while `make verify-fast`
  fails. Their messages say what to do next.
- Session scratch space is `.claude/scratch/` (not committed). Durable state
  goes in the active plan. Before a long context is compacted or a session
  ends with work unfinished, run `/handoff`.
- When you learn something a future session needs, put it where it belongs
  (`docs/`, a rule, a skill or a hook) with `/audit-agent-config`, rather than
  adding lines here.
