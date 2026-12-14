# CI and automation

What runs in GitHub Actions, what each workflow may do, and what a repository
administrator must configure. The rules every workflow follows are in
`.claude/rules/ci-workflows.md`; the threat model behind them is in
[agent security](../security/agent-security.md).

## Workflows

### CI (`.github/workflows/ci.yml`)

| | |
|---|---|
| Trigger | Every pull request, pushes to `main`, manual run |
| Does | Job `Verify`: `make setup`, `make verify`, `make security-scan`. Job `Functional tests` (after `Verify`): `make setup`, `make test-functional` |
| Permissions | `contents: read` |
| Needs | Variable `CONTRACT_STRICT` (optional; `1` makes a task that runs nothing fail) |
| Limits | 20 and 30 minutes; a newer run on the same ref cancels the older one |

This is the gate agents and developers run locally, so make it a required
status check. Add toolchain setup and services where the file is marked.

### Claude (`.github/workflows/claude.yml`)

| | |
|---|---|
| Trigger | A new issue comment, review comment or review, or an opened or assigned issue, whose text mentions `@claude` |
| Who can trigger | The workflow filters on the mention, on an author association of owner, member or collaborator, and on the pull request not coming from a fork. That filter is coarse; the access check is the action's own, which requires write access, rejects bot actors and skips fork pull requests |
| Does | Runs Claude Code on the request. Work lands on a branch and in a pull request; nothing is merged |
| Permissions | `contents: write`, `pull-requests: write`, `issues: write`, `id-token: write`, `actions: read`, on the job only |
| Needs | Secret `ANTHROPIC_API_KEY`, or `CLAUDE_CODE_OAUTH_TOKEN` with the commented input switched |
| Limits | 45 minutes, 40 turns; runs for the same issue or pull request queue instead of overlapping. `AGENT_HOOKS_RUN_PROJECT_CODE` is `off`, so the hooks check comments and paths but never run the branch's `Makefile` or scripts in a job that holds secrets; the `Verify` job runs the gate instead |

### Claude code review (`.github/workflows/claude-code-review.yml`)

| | |
|---|---|
| Trigger | Pull request opened, updated, reopened or marked ready |
| Skips | Drafts, and pull requests from forks (they receive no secrets) |
| Does | Runs the code review plugin from the official plugin marketplace and posts findings as inline comments, applying `REVIEW.md`. The marketplace is fetched at its default branch: the action accepts only a plain repository URL, so it cannot be pinned to a commit. To remove that dependency, mirror the marketplace into a repository you control and point `plugin_marketplaces` at it |
| Permissions | `contents: read`, `pull-requests: write`, `id-token: write` |
| Needs | Secret `ANTHROPIC_API_KEY` |
| Limits | 30 minutes, 40 turns; the only extra tool allowed is the inline-comment tool. Only the repository name and pull request number enter the prompt |

### Claude security review (`.github/workflows/claude-security-review.yml`)

| | |
|---|---|
| Trigger | Same events and skips as the code review |
| Does | Security-focused review of the diff; comments on the pull request |
| Permissions | `contents: read`, `pull-requests: write` |
| Needs | Secret `ANTHROPIC_API_KEY`; variable `CLAUDE_SECURITY_REVIEW_MODEL` (optional) |
| Limits | 30 minutes. The action is not hardened against prompt injection, which is why it never runs on fork pull requests and has read-only repository access. It publishes no version tags, so it is pinned to a commit of its main branch |

It complements dependency scanning, secret scanning and the human review that
[tier 2 changes](../workflow/risk-tiers.md) require. It replaces none of them.

### Docs gardening (`.github/workflows/docs-gardening.yml`)

| | |
|---|---|
| Trigger | Mondays at 05:23 UTC, and manual run. Scheduled workflows run only from the default branch |
| Does | Job 1 runs `make docs-check` and `make agent-config-check`. Job 2 runs the `garden-docs` skill and opens a draft pull request with verified fixes and open questions |
| Permissions | Job 1: `contents: read`. Job 2: `contents: write`, `pull-requests: write`, `id-token: write` |
| Needs | Secret `ANTHROPIC_API_KEY` |
| Limits | 10 and 45 minutes, 60 turns. GitHub attributes a scheduled run to a repository user; if that user is a bot, the action refuses to run until the bot is listed in its `allowed_bots` input |

### Copilot setup steps (`.github/workflows/copilot-setup-steps.yml`)

| | |
|---|---|
| Trigger | Used by GitHub Copilot cloud agent sessions that run on GitHub Actions; also runs when the file itself changes, and manually, so it can be tested |
| Does | Checks out the repository, installs `jq` if missing (the hooks need it) and runs `make setup` |
| Permissions | `contents: read` |
| Limits | 30 minutes. The job must keep the name `copilot-setup-steps`, and the file must be on the default branch |

## Secrets and variables

| Name | Kind | Used by | Required |
|------|------|---------|----------|
| `ANTHROPIC_API_KEY` | Secret | The three Claude workflows and docs gardening | Yes, unless the token below is used |
| `CLAUDE_CODE_OAUTH_TOKEN` | Secret | Alternative to the key for the workflows that use the Claude Code action | Alternative |
| `CONTRACT_STRICT` | Variable | CI | Recommended: `1` once the stack is wired |
| `CLAUDE_SECURITY_REVIEW_MODEL` | Variable | Security review | No |

Secrets for the Copilot cloud agent are separate and live in the repository's
Copilot settings ([MCP servers](mcp-servers.md)).

## Rules every workflow follows

- Top-level `permissions: contents: read`; more only per job, only as needed.
- Third-party actions are pinned to a full commit SHA with the version in a
  trailing comment. `.github/dependabot.yml` keeps the pins current.
- Text an outsider controls (titles, bodies, comments, branch names, commit
  messages) never appears in a script or a prompt. Workflows pass identifiers
  and let the agent fetch the content as data.
- `pull_request`, never `pull_request_target`, for anything that checks out
  or runs pull request code.
- Every job has `timeout-minutes`; agent jobs also have a turn cap and a
  stated set of people who may trigger them. The scheduled gardening job,
  which can push and which nobody watches, lists its tools and sets
  `--permission-mode default` so the list is enforced.
- An agent job that holds secrets and checks out a pull request sets
  `AGENT_HOOKS_RUN_PROJECT_CODE: "off"` and `persist-credentials: false`.
- Logic lives in the `Makefile`, not in workflow files.

`scripts/agent-config/validate.py` checks several of these on every
`make agent-config-check`: a missing top-level permissions block, any use of
`pull_request_target` and untrusted event text interpolated outside an `env:`
assignment, and an action not pinned to a commit SHA are all errors.

On pull request events the Claude Code action restores `.claude/`,
`.mcp.json`, `CLAUDE.md` and `AGENTS.md` from the base branch before running.
A pull request therefore cannot rewrite the instructions, hooks or servers of
the agent that reviews it; changes to them take effect only after merge.

## Headless Claude Code in your own steps

Claude Code runs without a terminal with `claude -p`. Useful flags:
`--output-format json` for a machine-readable result, `--max-turns` to bound
the run, `--allowedTools` to list what it may use and `--permission-mode` to
set how permissions are handled. Project hooks and `deny` rules still apply.

```yaml
- name: Summarise the failing tests
  if: failure()
  env:
    ANTHROPIC_API_KEY: ${{ secrets.ANTHROPIC_API_KEY }}
  run: |
    make test > test.log 2>&1 || true
    claude -p "Read test.log and list each failing test with its likely cause. Change nothing." \
      --output-format json --max-turns 8 --allowedTools "Read,Grep,Glob" > summary.json
```

Keep such steps read-only unless the job is one of the agent workflows above,
and never build the prompt from event text.

## Platform review features

- **GitHub Copilot code review and cloud agent** are enabled in repository
  and organisation settings, not in a file. They read
  `.github/copilot-instructions.md`, the path instructions under
  `.github/instructions/`, `AGENTS.md` and `REVIEW.md`. The cloud agent also
  runs the hooks registered in `.github/hooks/policy.json`.
- **Managed Claude Code review**, where enabled, reads `REVIEW.md` from the
  base branch, for the same reason the action restores configuration from it.
- All of them apply one checklist. Change review behaviour in `REVIEW.md`,
  not per tool ([review policy](../workflow/review-policy.md)).
