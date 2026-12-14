# Claude-Best-practices

An agent-ready repository template: everything a team of AI coding agents
needs to work in a codebase autonomously and pass review the first time, for
**Claude Code** and **GitHub Copilot** together, from one set of sources.

It is stack-agnostic. Copy it into a repository, fill in the marked
placeholders, wire your build and test commands into the `make` contract, and
both tools pick up the same instructions, rules, skills, agents and guardrails.

## What is in it

| Part | Where | What it does |
|------|-------|--------------|
| Instructions | [`AGENTS.md`](AGENTS.md), [`CLAUDE.md`](CLAUDE.md), [`.github/copilot-instructions.md`](.github/copilot-instructions.md) | One canonical file every tool reads, plus a short tool-specific note each |
| Path rules | `.claude/rules/` → `.github/instructions/` | Conventions that load only for matching files: comments, code quality, secure coding, tests, docs, CI, shell, migrations, agent config |
| Skills | `.claude/skills/` | 18 repeatable procedures: local setup, running unit and functional tests, verifying, planning, implementing, orchestrating, reviewing, security checks, docs, ADRs, pull requests, issue fixing, debugging, handoff, exploration, docs gardening, config audits |
| Subagents | `.claude/agents/` → `.github/agents/` | 8 specialists with least-privilege tools: architect, implementer, test engineer, code reviewer, security reviewer, docs writer, debugger, acceptance verifier |
| Hooks | `.claude/hooks/`, `.github/hooks/` | Deterministic gates shared by both tools: block secret access, destructive commands and pushes to protected branches; ask before guardrail changes; format, lint and check comments after each edit; refuse to finish while the gate fails |
| Settings | [`.claude/settings.json`](.claude/settings.json), [`.mcp.json`](.mcp.json) | Permissions, sandbox, hook wiring, MCP servers |
| Automation | `.github/workflows/` | CI gate, `@claude` on issues and pull requests, automated code and security review, weekly docs gardening, Copilot environment setup |
| Review | [`REVIEW.md`](REVIEW.md), pull request and issue templates, `CODEOWNERS` | One checklist for human and AI reviewers; evidence in every pull request |
| Knowledge base | [`docs/`](docs/index.md) | Workflow (the agentic development life cycle), standards, security, guides, runbooks, ADRs, spec and plan templates, reference |
| Tooling | [`Makefile`](Makefile), `scripts/` | The command contract, the generator that keeps Copilot's files in sync, validators and policy tests |

## The ideas behind it

1. **One source, two tools.** `AGENTS.md` is canonical. Rules and agents are
   written once under `.claude/` and generated into Copilot's formats. Hooks
   for both tools call the same policy scripts.
2. **A map, not a manual.** The instruction file stays near 100 lines and
   points into `docs/`. Agents load detail when they need it.
3. **Gates over prose.** Anything that must hold every time is a hook, a
   permission rule or a CI check. Prose is for judgement.
4. **The author never grades its own work.** Verification and review run in
   fresh, read-only contexts before a human sees the pull request.
5. **Humans gate what cannot be undone.** Agents plan, build, verify and open
   draft pull requests. People approve specs for risky work, and people merge.
6. **The configuration learns.** Every agent mistake becomes a doc, a rule, a
   skill or a gate, and whatever stops earning its place is removed.

More in [golden principles](docs/golden-principles.md) and the
[architecture decision records](docs/adr/README.md).

## Quick start

```bash
make doctor          # check the tools the agent tooling needs
make setup           # install dependencies for the detected stack
make verify          # lint, types, tests, agent-config validation, docs check
```

Then, in Claude Code: `/setup-local`, `/plan-change <what you want>`,
`/implement-plan <plan>`, `/review-change`. In GitHub Copilot the same
instructions, rules, agents and skills apply; assign an issue created from the
"Agent task" form to the cloud agent.

## Adopting it in your repository

Follow [adopting this template](docs/guides/adopting-this-template.md). In
short:

1. Copy `.claude/`, `.github/`, `docs/`, `scripts/`, `AGENTS.md`, `CLAUDE.md`,
   `REVIEW.md`, `Makefile` and `.mcp.json`.
2. Fill in every placeholder: `grep -rn "ADOPT" .`
3. Wire your stack into the [command contract](docs/guides/command-contract.md).
4. Replace the owners in `.github/CODEOWNERS`, add the repository secrets, and
   protect the default branch with a ruleset.
5. Run `make verify`, then remove the rules, skills and agents you do not need.

## How the pieces fit

```
                AGENTS.md  (canonical instructions, the map)
                /                              \
        CLAUDE.md                     .github/copilot-instructions.md
            |                                    |
  .claude/rules  ---- make sync-agent-config --> .github/instructions
  .claude/agents ---- make sync-agent-config --> .github/agents
  .claude/skills  (read by both tools)
            |                                    |
  .claude/hooks/*.sh                  .github/hooks/scripts/*.sh
             \                                  /
              .claude/hooks/policy/  (one rule set)
                              |
           make verify  ->  scripts/dev/run.sh  ->  your stack
```

Details: [agent configuration map](docs/reference/agent-config-map.md),
[tool compatibility matrix](docs/reference/tool-compatibility.md).

## Honest limits

- Hooks are guardrails against mistakes, not a security boundary. Use the
  sandbox, least-privilege tokens, code owners and branch protection as the
  boundary ([agent security](docs/security/agent-security.md)).
- The scripts, hooks, generator and validators in this repository are tested
  here. The hosted pieces (review workflows, the Copilot cloud agent) follow
  the vendors' documentation and need your secrets and settings before they
  run; see [sources](docs/reference/sources.md) for what was verified.
- No configuration makes agents flawless. This one makes failures rarer,
  catches them before review, and gives each one a place to be fixed for good.

## Background

The setup follows the practices in the Claude Certified Architect exam guides
([mapping](docs/reference/certification-mapping.md)), the current Claude Code
and GitHub Copilot documentation, and published work on agent-ready
repositories ([sources](docs/reference/sources.md)).

## License

Apache License 2.0. See [LICENSE](LICENSE).
