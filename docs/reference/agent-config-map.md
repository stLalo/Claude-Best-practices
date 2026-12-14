# Agent configuration map

Every file that shapes how AI agents behave in this repository: what it is
for, which tool reads it, and whether it is written by hand or generated. To
change any of it, follow
[extending the agent configuration](../guides/extending-the-agent-config.md).
Which tool reads which file on which surface is in the
[tool compatibility matrix](tool-compatibility.md).

## The layers

| Layer | Answers | Loaded | Strength |
|-------|---------|--------|----------|
| Instruction files | What every session must know | Every session | Guidance |
| Path rules | Conventions for this kind of file | When a matching file is touched | Guidance |
| Skills | How to carry out a procedure | When the task matches, or on `/name` | Guidance |
| Subagents | Who does a specialised job, with which tools | When delegated to | Guidance plus tool limits |
| Hooks | What must happen or must not happen, every time | On tool events | Enforcement |
| Permissions and sandbox | What the agent may touch at all | Always | Enforcement |
| CI and code owners | What may reach the default branch | On pull requests | Enforcement |
| Knowledge base | Everything else | On demand, by following links | Reference |

Guidance is followed most of the time. Anything that must hold every time
lives in an enforcement layer
([ADR 0004](../adr/0004-deterministic-gates-in-hooks.md)).

## Instruction files

| File | Purpose | Read by | Edited |
|------|---------|---------|--------|
| `AGENTS.md` | The canonical instructions: commands, workflow, boundaries, map of `docs/` | Claude Code (through the import in `CLAUDE.md`), GitHub Copilot, other agents | By hand; keep near 100 lines |
| `CLAUDE.md` | Imports `AGENTS.md`, then Claude Code specifics | Claude Code; Copilot cloud agent, code review and CLI | By hand |
| `.github/copilot-instructions.md` | Pointer to `AGENTS.md`, then Copilot specifics | GitHub Copilot | By hand |
| `REVIEW.md` | Review checklist, severities, what not to report | Reviewer agents, Claude Code review, Copilot code review, humans | By hand |

Why `AGENTS.md` is the single source:
[ADR 0002](../adr/0002-agents-md-as-canonical-instructions.md).

## Path rules

| Source (edit this) | Generated mirror (never edit) | Applies to |
|--------------------|-------------------------------|------------|
| `.claude/rules/code-comments.md` | `.github/instructions/code-comments.instructions.md` | Source files and shell scripts |
| `.claude/rules/code-quality.md` | `.github/instructions/code-quality.instructions.md` | Source files |
| `.claude/rules/secure-coding.md` | `.github/instructions/secure-coding.instructions.md` | Source files, SQL, Dockerfiles, Terraform |
| `.claude/rules/testing.md` | `.github/instructions/testing.instructions.md` | Test files and test directories |
| `.claude/rules/documentation.md` | `.github/instructions/documentation.instructions.md` | `docs/` and root Markdown files |
| `.claude/rules/ci-workflows.md` | `.github/instructions/ci-workflows.instructions.md` | Workflows and composite actions |
| `.claude/rules/agent-config.md` | `.github/instructions/agent-config.instructions.md` | Everything in this map |
| `.claude/rules/shell-scripts.md` | `.github/instructions/shell-scripts.instructions.md` | Shell scripts and the Makefile |
| `.claude/rules/database-migrations.md` | `.github/instructions/database-migrations.instructions.md` | Migrations and SQL |

`make sync-agent-config` regenerates the mirrors; `make agent-config-check`
fails when they differ
([ADR 0005](../adr/0005-single-source-for-rules-and-agents.md)).

## Skills and subagents

- Skills: `.claude/skills/`, one directory per skill with a `SKILL.md`. Both
  tools read this directory, so there is no mirror by default.
- Subagents: `.claude/agents/`, mirrored to `.github/agents/` as Copilot
  custom agents with the tool list translated.

The catalogue of all 18 skills and 8 subagents, with when to use each, is in
the [agent catalog](../workflow/agent-catalog.md).

## Hooks

| File | Role |
|------|------|
| `.claude/settings.json` | Registers the Claude Code hooks, permission rules and sandbox |
| `.claude/hooks/` | Claude Code adapters: one script per hook event |
| `.claude/hooks/policy/` | The rules themselves, shared by both tools |
| `.github/hooks/policy.json` | Registers the GitHub Copilot hooks |
| `.github/hooks/scripts/` | Copilot adapters that call the same policy scripts |

Each hook, its event and its verdicts: [hooks reference](hooks.md).

## Settings, MCP and automation

| File | Purpose |
|------|---------|
| `.claude/settings.json` | Permission mode, allow / ask / deny rules, hooks, sandbox, enabled MCP servers |
| `.mcp.json` | MCP servers shared by Claude Code, VS Code and Copilot CLI ([guide](../guides/mcp-servers.md)) |
| `.github/workflows/` | CI gate, agent workflows, Copilot environment setup ([guide](../guides/ci-and-automation.md)) |
| `.github/CODEOWNERS` | Humans who must approve changes to the guardrails |
| `.github/pull_request_template.md` | The evidence every pull request carries |
| `.github/ISSUE_TEMPLATE/` | Issue forms, including one for briefing an agent |
| `.github/dependabot.yml` | Keeps pinned actions and dependencies current |

## Tooling behind the configuration

| File | Purpose |
|------|---------|
| `Makefile` | The command contract every agent, hook and workflow calls ([guide](../guides/command-contract.md)) |
| `scripts/dev/run.sh` | Detects the stack and runs the task, or an override |
| `scripts/dev/doctor.sh` | Checks the tools the agent tooling needs |
| `scripts/dev/secret-scan.sh` | Scans tracked files for credentials |
| `scripts/agent-config/sync.py` | Generates the Copilot mirrors |
| `scripts/agent-config/validate.py` | Validates every file in this map |
| `scripts/agent-config/check_docs.py` | Checks links, orphan pages and stale paths |
| `scripts/agent-config/tests/test_policies.sh` | Regression tests for the hook policies |

## Local, uncommitted state

`.claude/scratch/` holds per-machine state and is ignored by git: stop-gate
results, the hook decision log, the configuration audit log, the setup log
and the handoff note. `.claude/settings.local.json` and `CLAUDE.local.md`
hold personal overrides and are also ignored.
