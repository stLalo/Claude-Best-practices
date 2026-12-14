# Agent and skill catalog

The subagents and skills this repository provides, and when each is used.

Sources of truth are `.claude/agents/*.md` and `.claude/skills/<name>/SKILL.md`.
The frontmatter in those files is authoritative for tools and settings; this
page is the overview. GitHub Copilot's agent definitions in `.github/agents/`
are generated from `.claude/agents/` by `make sync-agent-config`, and Copilot
reads the skills directly from `.claude/skills/`. See
[ADR 0005](../adr/0005-single-source-for-rules-and-agents.md).

## Subagents

| Name | Role | Write scope | The coordinator delegates when | Model guidance |
| --- | --- | --- | --- | --- |
| `architect` | Designs the change; writes specs, plans and ADRs | `docs/specs/`, `docs/plans/`, `docs/adr/` only | A tier 1 or 2 change needs a spec, plan or decision record | Most capable tier; design errors are the most expensive |
| `implementer` | Writes code and tests for one planned task | Source and tests | A plan task is ready and self-contained | Default tier |
| `test-engineer` | Writes and runs tests; strengthens weak ones | Tests and fixtures | Coverage of changed behaviour is missing, or functional tests are needed | Default tier |
| `code-reviewer` | Reviews a diff for correctness and maintainability | None (read-only) | Any change is ready for review | Most capable tier |
| `security-reviewer` | Reviews a diff for vulnerabilities and agent-configuration threats | None (read-only) | The change is tier 2 or security-relevant | Most capable tier |
| `docs-writer` | Keeps documentation in step with the code | `docs/`, `README.md`, `CHANGELOG.md` only | Behaviour, commands or structure changed | Default tier |
| `debugger` | Finds the root cause of a failure before any fix | Temporary diagnostics; source and tests only when asked to apply the fix | A test or check fails and the cause is not obvious | Most capable tier |
| `acceptance-verifier` | Checks finished work against the spec and acceptance criteria | None (read-only, runs commands) | Implementation claims to be complete | Default tier |

Notes:

- Read-only agents have no edit tools, so they report findings and the author
  fixes them. That keeps review independent
  ([review-policy.md](review-policy.md)).
- `architect` and `docs-writer` are held to their write scope by the
  `.claude/hooks/restrict-writes.sh` hook declared in their definitions, and
  the two reviewers' shells are limited to inspection commands by
  `.claude/hooks/readonly-bash.sh`. These front-matter hooks run in Claude
  Code; in GitHub Copilot the tool list is the limit
  ([compatibility](../reference/tool-compatibility.md)).
- Model guidance names a tier, not a model. Set the `model` field per agent in
  `.claude/agents/` to match what your plan offers; `inherit` uses the
  session's model. <!-- ADOPT: choose models per agent for your budget. -->

## Skills

Run a skill by typing `/<name>`; the model can also load most of them when the
task matches the description.

| Name | Purpose | Invoked by |
| --- | --- | --- |
| `setup-local` | Set up the repository on a fresh machine with `make setup` and diagnose what is missing | Model or user |
| `run-tests` | Run unit and integration tests through the command contract and interpret failures | Model or user |
| `run-functional-tests` | Start what the system needs and run `make test-functional` | Model or user |
| `verify-change` | Run the full verification and report evidence against the definition of done | Model or user |
| `plan-change` | Interview for requirements, then write the spec and plan | Model or user |
| `implement-plan` | Execute a plan task by task, test-first, updating its progress log | Model or user |
| `orchestrate` | Split work across subagents and verify what they return | Model or user |
| `review-change` | Run independent reviewers over the current change and validate findings | Model or user |
| `security-check` | Run the security review on the current change | Model or user |
| `update-docs` | Update documentation affected by the current change | Model or user |
| `write-adr` | Record an architecture decision in `docs/adr/` | Model or user |
| `open-pr` | Push the branch and open a draft pull request | User only |
| `fix-issue` | Take an issue from reproduction to a verified fix | Model or user |
| `diagnose-failure` | Find the root cause of a failing test, build or check | Model or user |
| `handoff` | Write `.claude/scratch/HANDOFF.md` for the next session | Model or user |
| `explore-codebase` | Answer a question about the code in a separate context | Model or user |
| `garden-docs` | Find and fix stale, orphaned or contradictory documentation | Model or user |
| `audit-agent-config` | Check the harness for drift, dead rules and missing coverage | Model or user |

`open-pr` is user-only because it publishes work outside the machine. Skill
names avoid the commands built into Claude Code (for example `/code-review`,
`/security-review`, `/debug`), which remain available alongside these.

## Choosing between them

| You need | Use |
| --- | --- |
| A procedure followed the same way each time | A skill |
| Work done in a separate context, with different tools | A subagent |
| A convention for particular files | A rule in `.claude/rules/` |
| Something that must happen every time | A hook |

See [extending-the-agent-config.md](../guides/extending-the-agent-config.md) to
add one, and [orchestration.md](orchestration.md) for delegation patterns.
