---
# GENERATED from .claude/rules/agent-config.md - edit that file, then run: make sync-agent-config
applyTo: ".claude/**,.github/agents/**,.github/instructions/**,.github/hooks/**,.github/copilot-instructions.md,AGENTS.md,CLAUDE.md,REVIEW.md,.mcp.json"
---

# Agent configuration

Map of which file does what, and for which tool:
`docs/reference/agent-config-map.md`. How to extend it:
`docs/guides/extending-the-agent-config.md`.

- Each fact has one home. `AGENTS.md` holds what every agent needs in every
  session; `.claude/rules/` holds conventions for particular files; skills
  hold procedures; hooks hold whatever must happen every time. Choose the home
  before writing.
- `.github/instructions/*.instructions.md` and `.github/agents/*.agent.md` are
  generated from `.claude/rules/` and `.claude/agents/`. Edit the source and
  run `make sync-agent-config`.
- Keep `AGENTS.md` near 100 lines. Before adding a line, ask whether an agent
  would get the task wrong without it; before leaving, delete a line that no
  longer earns its place.
- Phrase instructions as what to do, with the reason. A rule that must never
  be broken gets a hook, a permission rule or a CI check, because prose is
  followed most of the time, not every time.
- Give each subagent the fewest tools its role needs, and write its
  description so the coordinator can tell when to delegate to it.
- Skill descriptions state what the skill does and when to use it, in the
  third person, key use first. Skills with side effects outside the repository
  set `disable-model-invocation: true`.
- Hook scripts parse input with `jq`, quote every variable, use paths under
  `CLAUDE_PROJECT_DIR`, and block with a message that says what to do instead.
- Run `make agent-config-check` after any change here. Changes to settings,
  hooks, workflows and MCP servers need human approval.
