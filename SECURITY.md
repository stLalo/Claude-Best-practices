# Security policy

## Reporting a vulnerability

Report vulnerabilities privately through the repository's **Security** tab
("Report a vulnerability"). Do not open a public issue, and do not include
exploit details in pull requests or discussions.

<!-- ADOPT: add a contact address or an internal channel if your organisation
uses one, and state your response-time targets. -->

Include what you found, where (file, endpoint or workflow), how to reproduce
it, and the impact you expect. You will get an acknowledgement, and a fix or a
decision will follow in a private advisory.

## Scope

In addition to the project's own code, the agent configuration is in scope,
because it decides what AI agents may do here:

- `.claude/` (settings, hooks, rules, skills, subagents)
- `.github/` (workflows, hooks, instructions, agents, code owners)
- `.mcp.json` and `scripts/agent-config/`
- instruction files: `AGENTS.md`, `CLAUDE.md`, `REVIEW.md`

Examples of reportable problems: a way to make an agent or workflow act on
instructions hidden in an issue, a pull request or a document; a hook rule
that can be bypassed in ordinary use; a workflow with more token permission
than it needs; a path that exposes a secret to an agent.

## If a secret was exposed

Rotate the credential first, then remove it from the repository and its
history. Follow [the incident runbook](docs/runbooks/agent-incident.md).

## How this repository is protected

See [agent security](docs/security/agent-security.md) for the layers
(sandbox, permission rules, hooks, code owners, CI) and
[the threat model](docs/security/threat-model.md).
