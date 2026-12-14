# Local setup

How to get from a fresh clone to a green gate. Agents run this through the
`setup-local` skill; the steps are the same for a human.

## Prerequisites

`make doctor` checks these and exits non-zero when a required tool is missing.

| Tool | Status | Needed for |
|------|--------|------------|
| `git` | required | Version control |
| `bash` | required | Hook and contract scripts |
| `jq` | required | Hooks parse their input with it; the guard hooks deny tool calls without it |
| `python3` | required | Agent-configuration and docs validators (standard library only) |
| `make` | required | The command contract |
| `gh` | recommended | Pull request and issue skills |
| `shellcheck` | recommended | Linting hook scripts after an edit |
| `gitleaks` | recommended | Deeper secret scanning in `make security-scan` |

<!-- ADOPT: list the toolchain your stack needs (runtime versions, package
manager, database client) and how to install each. -->

## Steps

```bash
make setup         # checks the tools, installs dependencies, prepares the environment file
make verify-fast   # format check, lint, type check, unit tests
```

A failure in the second command on a clean checkout is a pre-existing
problem: report the failing command and its output before changing anything.

## What `make setup` does

1. Runs `make doctor` and stops if a required tool is missing.
2. Runs the `setup` task of the [command contract](command-contract.md) for
   every stack detected at the repository root:

   | Detected by | Install command |
   |-------------|-----------------|
   | `package.json` | `npm ci` (or `npm install` without a lockfile), `pnpm install --frozen-lockfile`, `yarn install --immutable`, or `bun install --frozen-lockfile`, chosen by the lockfile present |
   | `pyproject.toml`, `requirements.txt` or `setup.py` | `uv sync`, `poetry install`, or `pip install` from `requirements-dev.txt`, `requirements.txt` or the project's `dev` extra, in that order of preference |
   | `go.mod` | `go mod download` |
   | `Cargo.toml` | `cargo fetch` |

3. Copies `.env.example` to `.env` when `.env` does not exist yet.

The environment file holds real values and stays on the machine. Agents never
read or edit it: the permission rules and hooks deny it. Variable names and
safe defaults live in `.env.example`; when a value is missing, an agent tells
the human which variable to set.

## Services

<!-- ADOPT: the services the functional tests need (database, queue, cache,
emulator), the command that starts them (for example a compose file), the
ports they use, and how to reset their data. -->

Until this section is filled in, `make test-functional` only works for stacks
whose functional tests need nothing running.

## Claude Code

- Trust the workspace when prompted. The `allow` rules in
  `.claude/settings.json` apply only in a trusted workspace; `deny` and `ask`
  rules and the hooks apply regardless.
- Hooks need `jq`. Without it the two guard hooks (shell commands and file
  access) block every call and say so; the session-start hook prints the
  reason.
- In a cloud session (`CLAUDE_CODE_REMOTE=true`), `.claude/hooks/session-start.sh`
  runs `make setup` once at startup and writes the output to
  `.claude/scratch/setup.log`. If it fails, the session is told to read that
  log before running tests.
- The sandbox in `.claude/settings.json` limits network access to the listed
  package registries and GitHub hosts. Add a host there (a governance change)
  if your dependencies come from elsewhere.

## GitHub Copilot

- The cloud agent's environment is prepared by
  `.github/workflows/copilot-setup-steps.yml`, which installs `jq` if needed
  and runs `make setup`. Add your toolchain setup to that workflow.
- In an editor or the command line, Copilot uses your local environment: run
  the steps above first.

## Secrets

| Variable | Needed for | Required |
|----------|------------|----------|
| `GITHUB_MCP_TOKEN` | The GitHub MCP server in `.mcp.json` ([MCP servers](mcp-servers.md)) | No. Without it that server fails to authenticate and the `gh` command line is used instead |

<!-- ADOPT: the variables your application needs, by name only, and where a
developer obtains each value. -->

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| Every tool call is blocked with a message about `jq` | `jq` is not installed | Install it, then `make doctor` |
| `SKIP: nothing to run` for a task | No stack detected at the repository root and no override exists | Wire the task: [command contract](command-contract.md) |
| A task fails with exit status 3 | `CONTRACT_STRICT=1` and the task ran nothing | As above |
| `make setup` fails in `doctor` | A required tool is missing | Install the tool named in the output |
| A hook denied or blocked an action | A guardrail fired | [Hook blocked runbook](../runbooks/hook-blocked.md) |
| Commands pass locally and fail in CI | Different tool versions or a missing service | Compare with `.github/workflows/ci.yml`; see [running tests](running-tests.md) |
