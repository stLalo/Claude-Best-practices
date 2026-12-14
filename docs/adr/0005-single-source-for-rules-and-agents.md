# 0005. Single source for rules and agents

- Status: accepted
- Date: 2026-12-14
- Deciders: repository maintainers

## Context and problem statement

Claude Code and GitHub Copilot each have a format for path-scoped guidance and
for custom agents:

| Concept | Claude Code | GitHub Copilot |
| --- | --- | --- |
| Path-scoped rules | `.claude/rules/*.md` with `paths:` | `.github/instructions/*.instructions.md` with `applyTo:` |
| Custom agents | `.claude/agents/*.md` | `.github/agents/*.agent.md` |
| Skills | `.claude/skills/<name>/SKILL.md` | Reads `.claude/skills/` |
| Reusable prompts | Skills | `.github/prompts/` (legacy) |

Maintaining both formats by hand guarantees they diverge. Which files are
written by people, and which are derived?

## Decision drivers

- One edit must update both tools.
- Divergence must be detected automatically, not by review.
- Derived files must not be hand-edited.
- No content should be loaded twice by a tool that reads both directories.

## Considered options

1. Maintain both sets by hand.
2. Write only the Claude Code files and rely on Copilot reading `.claude/`.
3. Write only the Copilot files.
4. Treat the `.claude/` files as sources and generate the Copilot files.

## Decision outcome

Chosen option: **`.claude/` is the source; Copilot's rule and agent files are
generated**, because it gives every Copilot surface its native format while
keeping one place to edit.

- `.claude/rules/*.md` and `.claude/agents/*.md` are the sources.
- `scripts/agent-config/sync.py` generates
  `.github/instructions/*.instructions.md` (mapping `paths:` to `applyTo:`)
  and `.github/agents/*.agent.md` (mapping tool names to Copilot's aliases).
  Each generated file carries a `GENERATED from <source>` marker.
- Skills live only in `.claude/skills/`, which both tools read. They are not
  copied.
- `.github/prompts/` is not used; skills replace prompt files.
- Run `make sync-agent-config` after changing a source. The post-edit hook
  runs the generator automatically when an agent edits a rule or an agent
  definition.

### Consequences

- Good: one edit, both tools.
- Good: rule bodies are identical in both locations, so a tool that reads
  both can de-duplicate them.
- Good: hand edits to generated files are blocked with a message naming the
  source file.
- Bad: sources must stay within what both formats can express: every rule
  has `paths:`, glob patterns avoid brace expansion, and agent prompts are
  written without tool-specific names.
- Bad: the generator is one more governance script to maintain.
- Bad: whether every Copilot surface reads `.claude/skills/` is not verified
  for all of them; see the compatibility reference.

### Confirmation

`make agent-config-check` runs `scripts/agent-config/sync.py --check` and fails
when a generated file differs from what its source would produce. It is part
of `make verify`, so CI fails on drift.
`.claude/hooks/policy/path-policy.sh` denies writes to any file carrying the
generated marker.

## Pros and cons of the options

### Maintain both by hand

- Good, because each file can use its tool's full feature set.
- Bad, because the copies diverge and nothing detects it.

### Only the Claude Code files

- Good, because there is nothing to generate.
- Bad, because not every Copilot surface reads `.claude/rules/` and
  `.claude/agents/`; the cloud agent needs agent files on the default branch
  in its own format.

### Only the Copilot files

- Good, because Copilot is fully served.
- Bad, because Claude Code does not read `.github/instructions/` or
  `.github/agents/`.

### Generate Copilot files from `.claude/`

- Good, because both tools get native files from one source.
- Bad, because of the lowest-common-denominator constraint noted above.

## More information

- What each file is and which tool reads it:
  [agent-config-map.md](../reference/agent-config-map.md) and
  [tool-compatibility.md](../reference/tool-compatibility.md).
- Adding a rule, agent or skill:
  [extending-the-agent-config.md](../guides/extending-the-agent-config.md).
- Shared instructions that are not path-scoped:
  [ADR 0002](0002-agents-md-as-canonical-instructions.md).
- Revisit when GitHub Copilot reads `.claude/rules/` and `.claude/agents/` on
  every surface; the generated files can then be removed.
