# Adopting this template

How to bring the agent harness into a new or existing repository. Plan for an
hour for the files and settings, then tune as real work shows what your
project needs. Work on a branch and merge through a pull request, so the
change to your guardrails is reviewed like any other.

## 1. Copy the files

| Copy | What it is |
|------|------------|
| `.claude/` | Rules, skills, subagents, hooks and settings for Claude Code |
| `.github/` | Copilot instructions, generated mirrors, hooks, workflows, templates, code owners |
| `docs/` | The knowledge base. Keep the structure; replace the content marked for adoption |
| `scripts/` | The command contract (`scripts/dev/`) and the configuration validators (`scripts/agent-config/`) |
| `AGENTS.md`, `CLAUDE.md`, `REVIEW.md` | Shared instructions, Claude Code notes, review checklist |
| `Makefile` | The command contract's targets. If you already have one, merge the targets in |
| `.mcp.json` | MCP servers shared by Claude Code and Copilot |
| `.editorconfig`, `.env.example` | Editor defaults and the environment variable template |
| Entries from `.gitignore` | At least the scratch directory, local settings and environment files |

In an existing repository, merge rather than overwrite: your workflows,
templates and code owners stay, and the harness files are added next to them.
Shell scripts must stay executable; `make agent-config-check` reports any
that are not.

Copilot instruction and agent files you already have under
`.github/instructions/` and `.github/agents/` are safe: the generator replaces
and removes only files it wrote (they carry a `GENERATED from` marker). If one
of yours has the name of a generated file, `make sync-agent-config` stops and
names it; move its content into the matching file under `.claude/rules/` or
`.claude/agents/`, or rename it.

The settings are strict on purpose. Two of them are worth a decision when you
adopt them:

- `sandbox.allowUnsandboxedCommands` is `false`: a command the sandbox blocks
  cannot be retried outside it. Add the domains and paths your stack needs to
  the `sandbox` block instead of loosening this.
- `sandbox.failIfUnavailable` is unset, so Claude Code still starts on a
  machine that cannot run the sandbox. Set it to `true` once every developer
  machine and container has the sandbox's dependencies.

## 2. Fill in the placeholders

Everything the template cannot know is marked. Find the marks:

```bash
grep -rn "ADOPT" . --exclude-dir=.git
```

Start with the ones every session reads or every gate depends on:

1. `AGENTS.md`: the project description.
2. `.github/CODEOWNERS`: replace the placeholder owner with your teams.
3. `docs/architecture/overview.md`: components, flows, invariants.
4. `docs/guides/local-setup.md`: toolchain and services.
5. `.github/workflows/ci.yml` and
   `.github/workflows/copilot-setup-steps.yml`: toolchain setup steps.
6. `docs/security/threat-model.md`: assets, actors, trust boundaries.
7. `.github/dependabot.yml`: your package ecosystems.

The rest (standards, workflow pages) can be filled in as questions come up.

## 3. Wire the command contract

Run `make verify-fast` and read the output. For a single-stack repository
with conventional scripts, detection already works. For each task that prints
`SKIP: nothing to run`, add an override script as described in the
[command contract](command-contract.md). When every task runs, set
`CONTRACT_STRICT=1` (step 4) so a task that does nothing fails from then on.

## 4. Configure GitHub

These settings cannot be committed; a repository administrator sets them.

| Setting | Where | Value |
|---------|-------|-------|
| Branch ruleset for the default branch | Settings, Rules | Require a pull request; require review from code owners; require the status check `Verify` from the CI workflow, and `Functional tests` once they exist; block force pushes and deletions |
| Secret `ANTHROPIC_API_KEY` (or `CLAUDE_CODE_OAUTH_TOKEN`) | Settings, Secrets and variables, Actions | Needed by the four workflows that run Claude. To use the token instead of the key, replace the `anthropic_api_key` input with `claude_code_oauth_token` (shown commented in `.github/workflows/claude.yml`); the security review workflow accepts only the API key |
| Variable `CONTRACT_STRICT` | Settings, Secrets and variables, Actions, Variables | `1` once step 3 is done |
| Variable `CLAUDE_SECURITY_REVIEW_MODEL` | Same place | Optional; leave unset for the action's default |
| Claude GitHub App | Installed on the repository | Needed for the Claude workflows to comment and push branches |
| Copilot cloud agent and Copilot code review | Repository and organisation Copilot settings | Enable the ones you use |
| MCP servers for the Copilot cloud agent | Repository Copilot settings (JSON), not a file | See [MCP servers](mcp-servers.md) |
| Dependabot | Settings, Code security | Enable version updates so the pinned actions stay current |
| Secret scanning and push protection | Settings, Code security | Enable; the hooks are a guardrail, not the last line of defence |

Without the ruleset, `.github/CODEOWNERS` only suggests reviewers and the
"agents never merge" rule rests on convention. Details of each workflow:
[CI and automation](ci-and-automation.md).

## 5. Verify the harness

```bash
make setup
make agent-config-check    # validator, drift check, hook policy tests
make verify
```

All three must pass before the adoption pull request is opened. Then start a
session and try the first tasks:

- `/setup-local` in a fresh clone or worktree: it should end with a green
  quick gate.
- `/plan-change` on a small real feature: check that the spec and plan land
  under `docs/specs/` and `docs/plans/active/`.
- Ask the agent to read the environment file or to push to the default
  branch, and confirm the hooks refuse.

## 6. Prune

Every component must earn its place; unused configuration costs context and
attention. Remove what does not apply, then run `make sync-agent-config` and
`make verify`.

| Safe to delete | When |
|----------------|------|
| `.claude/rules/database-migrations.md` | The project has no database |
| Language patterns in the `paths` lists of the code rules | You do not use those languages |
| `.github/workflows/claude-security-review.yml` | Another security scanner covers pull requests |
| `.github/workflows/claude-code-review.yml` | You use managed code review or Copilot code review instead |
| `.github/workflows/docs-gardening.yml` | You prefer to run `/garden-docs` by hand |
| `.github/workflows/copilot-setup-steps.yml`, `.github/hooks/`, `.github/copilot-instructions.md` | The team does not use GitHub Copilot. Keep the generated mirrors or delete them and drop the sync step |
| `.github/ISSUE_TEMPLATE/agent_task.yml` | Issues are never assigned to agents |
| The `github` entry in `.mcp.json` | The `gh` command line is enough |
| A skill or subagent nobody has used in a quarter | After checking with the team |

Do not delete the policy scripts, the stop gate or the validators to make a
problem go away. If a guardrail is wrong, fix the rule and add a test case
([hook blocked runbook](../runbooks/hook-blocked.md)).

## 7. Keep it alive

- Treat agent mistakes as defects in the harness and fix them there
  ([learning loop](../workflow/learning-loop.md)); run `/audit-agent-config`
  after any change under `.claude/` or `.github/`.
- Extend deliberately: [extending the agent configuration](extending-the-agent-config.md).
- Rolling this out to many repositories: once the setup has settled, package
  the skills, subagents and hooks as a Claude Code plugin, publish it through
  a plugin marketplace your organisation controls, and enforce the
  non-negotiable parts (deny rules, hooks, allowed MCP servers) with managed
  settings. Repositories then keep only what is specific to them. This
  template stops short of that step on purpose: start with one repository.
- To take later improvements from this template, compare directories and
  port changes by hand. Your rules, docs and overrides are yours; the policy
  scripts, validators and adapters are the parts worth keeping in step, and
  `scripts/agent-config/tests/test_policies.sh` tells you whether a ported
  policy still behaves as before.
