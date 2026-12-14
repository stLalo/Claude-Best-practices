# Architecture overview

The map of the system for agents and humans: what the parts are, where they
live and what must stay true. Keep it to what a newcomer cannot get faster
from the code. Decisions and their reasons live in the [ADRs](../adr/README.md).

The first half is a template for the adopting repository. The second half
describes the agent harness that ships with this template and is already
accurate.

## Purpose

<!-- ADOPT: two or three sentences. What the system does, who uses it, and the
one property it must never lose (for example: "never double-charges"). -->

## System context

<!-- ADOPT: the system as one box. Who and what talks to it (users, clients,
upstream and downstream services), over which protocols, and where the trust
boundaries are. A small ASCII diagram is enough. -->

## Main components

| Component | Responsibility | Location |
|-----------|----------------|----------|
| <!-- ADOPT: name --> | <!-- ADOPT: the one thing it owns --> | <!-- ADOPT: directory --> |
| <!-- ADOPT --> | <!-- ADOPT --> | <!-- ADOPT --> |

State the dependency direction between components (which may import which).
A direction that is not written down will be violated.

## Key data flows

<!-- ADOPT: the two or three flows that matter most, each as a numbered path
through the components above, from entry point to storage or response. Name
the file where each flow starts. -->

## External dependencies

| Dependency | Used for | Failure behaviour |
|------------|----------|-------------------|
| <!-- ADOPT: service, database, queue, API --> | <!-- ADOPT --> | <!-- ADOPT: retry, degrade, fail --> |

## Cross-cutting concerns

| Concern | How it is handled | Where |
|---------|-------------------|-------|
| Authentication and authorisation | <!-- ADOPT --> | <!-- ADOPT --> |
| Configuration and secrets | <!-- ADOPT: variable names are listed in the environment example file; values never enter the repository --> | <!-- ADOPT --> |
| Logging and observability | <!-- ADOPT --> | <!-- ADOPT --> |
| Error handling | <!-- ADOPT: error types, where errors are translated for clients --> | <!-- ADOPT --> |

## Where to change what

| Task | Start here |
|------|------------|
| <!-- ADOPT: add an endpoint --> | <!-- ADOPT: file or directory, and a past change to copy --> |
| <!-- ADOPT: add a database column --> | <!-- ADOPT --> |
| <!-- ADOPT: add a background job --> | <!-- ADOPT --> |

## Invariants

<!-- ADOPT: the rules that must hold everywhere, each with the test, lint rule
or CI check that confirms it. An invariant without a check will drift. -->

## Architecture of the agent harness in this template

Two tools, one shared configuration. Claude Code reads its own files
directly; GitHub Copilot reads the shared files plus mirrors generated from
the Claude Code sources, so a convention is written once.

```
              Claude Code                          GitHub Copilot
                   |                                      |
   CLAUDE.md (imports AGENTS.md)          .github/copilot-instructions.md
                   |                                      |
                   +---------------- AGENTS.md -----------+   shared map
                   |                                      |
        .claude/rules/*.md  --- sync.py --->  .github/instructions/*.instructions.md
        .claude/agents/*.md --- sync.py --->  .github/agents/*.agent.md
                   |                                      |
                   +----------- .claude/skills/ ----------+   shared procedures
                   |                                      |
        .claude/hooks/*.sh                    .github/hooks/scripts/*.sh
          (adapters)                            (adapters)
                   +------ .claude/hooks/policy/*.sh -----+   shared rules
                   |                                      |
        .claude/settings.json                 .github/hooks/policy.json
        (permissions, sandbox, hooks)         (hook registration)
                   |                                      |
                   +---------- .mcp.json, REVIEW.md ------+
                   |                                      |
                   +--- Makefile -> scripts/dev/run.sh -> the project's stack
                   |                                      |
                   +------------- docs/ knowledge base ---+
```

| Layer | What it holds | Location |
|-------|---------------|----------|
| Instructions | What every session needs: commands, workflow, boundaries, pointers | `AGENTS.md`, `CLAUDE.md`, `.github/copilot-instructions.md` |
| Path rules | Conventions that load when matching files are touched | `.claude/rules/`, mirrored to `.github/instructions/` |
| Skills | Repeatable procedures, loaded on demand | `.claude/skills/` |
| Subagents | Roles with their own context and least-privilege tools | `.claude/agents/`, mirrored to `.github/agents/` |
| Hooks | Rules that must hold every time, enforced in code | `.claude/hooks/`, `.github/hooks/`, shared logic in `.claude/hooks/policy/` |
| Settings | Permission rules, sandbox, hook registration | `.claude/settings.json` |
| MCP | External tool servers | `.mcp.json` |
| Command contract | One set of `make` targets for every stack | `Makefile`, `scripts/dev/run.sh` |
| Automation | CI gate, agent workflows, scheduled gardening | `.github/workflows/` |
| Knowledge base | Everything agents look up instead of guessing | `docs/` |
| Validation | Checks the layers above for errors and drift | `scripts/agent-config/` |

Properties the harness keeps:

- **One home per fact.** The mirrors are generated by
  `scripts/agent-config/sync.py` and checked for drift by
  `make agent-config-check`; hand edits to generated files are denied.
- **One policy for both tools.** The adapters only translate payloads; the
  verdicts come from the same scripts, so the tools cannot disagree.
- **One gate for agents, developers and CI.** All of them run `make verify`.
- **Progressive disclosure.** A session starts with the short map and loads
  rules, skills and docs only when the work calls for them.

Which file does what for which tool is in the
[agent configuration map](../reference/agent-config-map.md); hook behaviour is
in the [hooks reference](../reference/hooks.md); the reasoning is in ADRs
[0002](../adr/0002-agents-md-as-canonical-instructions.md) to
[0005](../adr/0005-single-source-for-rules-and-agents.md).
