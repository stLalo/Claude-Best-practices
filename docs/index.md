# Knowledge base

The system of record for this repository. `AGENTS.md` is the short map that
every agent session loads; this index is the full one. Every page under
`docs/` is reachable from here, and `make docs-check` fails when one is not.

The code and its tests outrank every page. When they disagree with a
document, follow the code and fix the document in the same change.

## Start here

| If you want to | Read |
|----------------|------|
| Get the repository running | [Local setup](guides/local-setup.md) |
| Run or write tests | [Running tests](guides/running-tests.md), [testing standard](standards/testing.md) |
| Understand how work flows from idea to merge | [Agentic development life cycle](workflow/adlc.md) |
| Know what "done" means | [Definition of done](workflow/definition-of-done.md) |
| Adopt this setup in another repository | [Adopting this template](guides/adopting-this-template.md) |
| Find out why a hook stopped you | [Hook blocked](runbooks/hook-blocked.md) |

## Workflow

How humans and agents work together.

- [Agentic development life cycle](workflow/adlc.md): phases, artefacts, gates
- [Risk tiers](workflow/risk-tiers.md): how much process a change needs
- [Orchestration](workflow/orchestration.md): coordinating several agents
- [Agent catalog](workflow/agent-catalog.md): every subagent and skill
- [Context management](workflow/context-management.md): keeping context small and correct
- [Review policy](workflow/review-policy.md): who reviews what, and how
- [Definition of done](workflow/definition-of-done.md)
- [Escalation and handoff](workflow/escalation-and-handoff.md): when to stop and ask
- [Learning loop](workflow/learning-loop.md): turning failures into configuration

## Architecture and decisions

- [Architecture overview](architecture/overview.md)
- [Golden principles](golden-principles.md): the rules behind the rules, and what enforces each
- [Architecture decision records](adr/README.md) ([template](adr/template.md))
- [Glossary](glossary.md)

## Standards

- [Coding standards](standards/coding-standards.md)
- [Code comments](standards/code-comments.md)
- [Testing](standards/testing.md)
- [Documentation](standards/documentation.md)
- [Git workflow](standards/git-workflow.md)

## Security

- [Secure coding](security/secure-coding.md)
- [Threat model](security/threat-model.md)
- [Agent security](security/agent-security.md): securing the harness itself

## Guides

- [Local setup](guides/local-setup.md)
- [Running tests](guides/running-tests.md)
- [Command contract](guides/command-contract.md): the `make` targets everything calls
- [Adopting this template](guides/adopting-this-template.md)
- [Extending the agent configuration](guides/extending-the-agent-config.md)
- [CI and automation](guides/ci-and-automation.md)
- [MCP servers](guides/mcp-servers.md)

## Specs and plans

- [Specs](specs/README.md): what and why ([template](specs/template.md))
- [Plans](plans/README.md): how, with progress and decision logs ([template](plans/template.md))
- [Active plans](plans/active/README.md) and [completed plans](plans/completed/README.md)

## Runbooks

- [Runbook index](runbooks/README.md)
- [A hook blocked an action](runbooks/hook-blocked.md)
- [An agent did something it should not have](runbooks/agent-incident.md)

## Reference

- [Agent configuration map](reference/agent-config-map.md): every file, who reads it
- [Hooks reference](reference/hooks.md): events, policies, verdicts
- [Tool compatibility matrix](reference/tool-compatibility.md): Claude Code and GitHub Copilot, surface by surface
- [Certification mapping](reference/certification-mapping.md): the Claude Certified Architect guides, mapped to this setup
- [Sources](reference/sources.md): the research behind it, with verification status

## Maintaining this knowledge base

One home per fact; link instead of copying. Change docs in the same pull
request as the behaviour they describe
([documentation standard](standards/documentation.md)). The weekly gardening
workflow and the `/garden-docs` skill catch what slips through.
