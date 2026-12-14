# Glossary

Terms used across this repository's instructions and documentation. Each entry
links to the page that defines the behaviour.

| Term | Meaning |
| --- | --- |
| ADLC | Agentic Development Life Cycle: the phases a change moves through, from Prepare to Learn, with the human approvals between them. See [adlc.md](workflow/adlc.md). |
| ADR | Architecture decision record: one accepted decision, its context, the options considered and how compliance is confirmed. Stored in `docs/adr/`. See [adr/README.md](adr/README.md). |
| Agent-ready | A repository where an agent can set up, build, test, find the relevant knowledge and learn what is forbidden without asking a human. |
| Cloud agent (Copilot) | GitHub Copilot's autonomous agent that works on an issue in a hosted environment and opens a draft pull request from a `copilot/` branch. Formerly called the coding agent. |
| Command contract | The fixed set of `make` targets (`setup`, `format`, `lint`, `typecheck`, `test`, `test-functional`, `build`, `verify-fast`, `verify`) that skills, hooks and CI call, so no agent configuration names a package manager. See [command-contract.md](guides/command-contract.md). |
| Coordinator | The agent session that owns a task, splits it, delegates parts to subagents and verifies what they return. See [orchestration.md](workflow/orchestration.md). |
| Eval set | A fixed list of 20 to 50 tasks taken from real failures, re-run when instructions or models change to check that the harness still works. See [learning-loop.md](workflow/learning-loop.md). |
| Fast track | The shortened lifecycle for tier 0 changes: no spec or plan, automated review plus one human approval. |
| Fingerprint (stop gate) | A hash of the commit, staged and unstaged changes and untracked files. The stop gate compares it with the last passing value, so a session that changed nothing is never made to run the checks. |
| Full track | The complete lifecycle for tier 1 and tier 2 changes: spec, plan, implementation, verification and independent review. |
| Gate | A point where work cannot continue until a check passes or a human approves. Deterministic gates are hooks and CI checks; human gates are approvals. |
| Governance files | Files that configure the guardrails themselves: `.claude/settings.json`, `.claude/hooks/`, `.github/workflows/`, `.github/hooks/`, `.github/CODEOWNERS`, `.mcp.json` and `scripts/agent-config/`. Edits prompt a human and need code-owner review. |
| Handoff | A note written to `.claude/scratch/HANDOFF.md` by `/handoff` so the next session can continue. See [escalation-and-handoff.md](workflow/escalation-and-handoff.md). |
| Harness | Everything around the model that shapes its behaviour: instruction files, rules, skills, subagents, hooks, permissions, MCP servers and CI. |
| Hook | A script the tool runs at a lifecycle event (before a tool call, after an edit, when the agent stops). Hooks are deterministic; they do not depend on the model choosing to comply. See [hooks.md](reference/hooks.md). |
| MCP | Model Context Protocol: the standard through which agents reach external tools and data. Servers are declared in `.mcp.json`. See [mcp-servers.md](guides/mcp-servers.md). |
| Plan (exec plan) | A living document in `docs/plans/active/` that lists the tasks, the test and verification command for each, a progress log and a decision log. See [plans/README.md](plans/README.md). |
| Risk tier | The classification (0 trivial, 1 standard, 2 high-risk) that decides which artifacts and reviews a change needs. See [risk-tiers.md](workflow/risk-tiers.md). |
| Rule | A Markdown file in `.claude/rules/` with a `paths:` list. It loads only when an agent works on a matching file. Mirrored to `.github/instructions/` for GitHub Copilot. |
| Skill | A procedure in `.claude/skills/<name>/SKILL.md` that loads on demand, by the model or by a user typing `/<name>`. |
| Spec | A document in `docs/specs/` stating what a change must do and why, with testable acceptance criteria. It does not say how. See [specs/README.md](specs/README.md). |
| Subagent | An agent defined in `.claude/agents/` that runs in its own context with its own tools and returns a result to the coordinator. See [agent-catalog.md](workflow/agent-catalog.md). |
| Worktree | A second working directory of the same repository on another branch (`git worktree`). Parallel agents that write code each get one so their edits cannot collide. |

## Verdicts and severities

| Term | Meaning |
| --- | --- |
| `allow` / `ask` / `deny` | The three verdicts a policy script returns for a command or file access. `ask` hands the decision to a human; `deny` blocks and says what to do instead. |
| `pass` / `fail` / `give-up` | The verdicts of `.claude/hooks/policy/verify-gate.sh`. `give-up` lets the agent stop after repeated failures and shows the failure to the human. |
| `blocker` / `major` / `minor` | Review finding severities. See [review-policy.md](workflow/review-policy.md). |

Terms for the files themselves (which file does what, for which tool) are in
[agent-config-map.md](reference/agent-config-map.md). The lifecycle the terms
belong to is in [adlc.md](workflow/adlc.md).
