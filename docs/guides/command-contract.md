# The command contract

Agents, hooks, skills and CI call a fixed set of `make` targets. The targets
mean the same thing in every repository; what they run is resolved per stack.
The agent configuration therefore never names a package manager or a test
runner, and stays identical across projects. The decision is recorded in
[ADR 0003](../adr/0003-stack-agnostic-command-contract.md).

## Targets

| Target | Meaning |
|--------|---------|
| `make help` | List the targets |
| `make doctor` | Check that the tools the agent tooling needs are installed |
| `make setup` | Run `doctor`, install dependencies, create the environment file from `.env.example` when it is missing |
| `make format` | Format all source files in place |
| `make format-check` | Fail if any file is not formatted |
| `make lint` | Run the linters |
| `make typecheck` | Run the static type checker |
| `make test` | Run the fast unit suite; narrow with `ARGS="<path or filter>"` |
| `make test-functional` | Run functional (end-to-end) tests |
| `make test-all` | `test` then `test-functional` |
| `make build` | Build the project |
| `make verify-fast` | `format-check`, `lint`, `typecheck`, `test`. The stop gate runs this |
| `make verify` | `verify-fast`, `agent-config-check`, `docs-check`. The definition-of-done gate; CI runs this |
| `make docs-check` | Check Markdown links, orphan pages under `docs/` and repository paths written in backticks |
| `make agent-config-check` | Validate the agent configuration, fail if the generated Copilot files differ from their sources, and run the hook policy tests |
| `make sync-agent-config` | Regenerate the Copilot files from `.claude/rules/` and `.claude/agents/` |
| `make security-scan` | Scan tracked files for committed secrets (`gitleaks` when installed, built-in patterns otherwise) |

## How a task is resolved

The stack tasks (`setup`, `format`, `format-check`, `lint`, `typecheck`,
`test`, `test-functional`, `build`) are dispatched by `scripts/dev/run.sh`:

1. **Override.** If `scripts/dev/tasks/<task>.sh` exists and is executable, it
   runs and nothing else does. Arguments are passed through.
2. **Detection.** Otherwise the task runs for every stack found at the
   repository root: Node (`package.json`), Python (`pyproject.toml`,
   `requirements.txt` or `setup.py`), Go (`go.mod`), Rust (`Cargo.toml`).
3. **Nothing ran.** The script prints `SKIP: nothing to run` and exits 0, or
   exits 3 when `CONTRACT_STRICT=1`. A silent pass would look like a green
   check, so the skip is always printed.

What detection runs, per stack:

| Task | Node (package script, first that exists) | Python | Go | Rust |
|------|------------------------------------------|--------|----|------|
| `format` | `format` | `ruff format .` | `gofmt -w .` | `cargo fmt` |
| `format-check` | `format:check`, `format-check` | `ruff format --check .` | `gofmt -l .` (fails if it lists files) | `cargo fmt --check` |
| `lint` | `lint` | `ruff check .` | `golangci-lint run`, or `go vet ./...` when it is not installed | `cargo clippy --all-targets -- -D warnings` |
| `typecheck` | `typecheck`, `type-check`, `tsc` | `mypy .` or `pyright`, whichever is configured; skipped when neither is | `go build ./...` | `cargo check --all-targets` |
| `build` | `build` | `python3 -m build` when `pyproject.toml` has a build system | `go build ./...` | `cargo build` |

Install and test commands are listed in [local setup](local-setup.md) and
[running tests](running-tests.md). A Node task with no matching package
script is skipped with a log line; add the script or an override.

## Wiring a stack, a monorepo or anything unusual

Write an override. It is an ordinary executable script, run from the
repository root, that must exit non-zero on failure:

```bash
#!/usr/bin/env bash
# scripts/dev/tasks/test.sh - unit tests for a two-package workspace.
set -euo pipefail

if [[ $# -gt 0 ]]; then
  # make test ARGS="..." narrows the run; pass the arguments through.
  exec pnpm --filter ./packages/api exec vitest run "$@"
fi

pnpm --filter ./packages/api exec vitest run
(cd services/worker && go test ./...)
```

Mark it executable (`chmod +x`). Overrides exist per task, so you can override
`test` and leave `lint` to detection. After wiring every task, set
`CONTRACT_STRICT=1` (in CI: the repository variable of that name) so a task
that silently does nothing fails.

## Single-file fast paths

The post-edit hooks call two extra tasks on the file that was just edited, so
feedback arrives in seconds instead of after a full run:

```bash
scripts/dev/run.sh format-file <path>
scripts/dev/run.sh lint-file <path>
```

They use only tools that are already installed and only when the project has
opted in. Unknown file types are a no-op.

| Files | `format-file` | `lint-file` |
|-------|---------------|-------------|
| JavaScript, TypeScript, JSON, CSS, Markdown, YAML, HTML, Vue, Svelte | `prettier --write`, only when a `.prettierrc*` file exists | `eslint` for script files, only when an `eslint.config.*` file exists |
| Python | `ruff format` | `ruff check` |
| Go | `gofmt -w` | none |
| Rust | `rustfmt` | none |
| Shell | none | `shellcheck` |

Project-local binaries in `node_modules/.bin` are preferred over global ones.
Both tasks can be overridden like any other.

## Rules for targets and overrides

- **Non-interactive.** No prompts, no pagers, no watch mode. An agent or a CI
  job cannot answer a question.
- **Idempotent.** Safe to run twice in a row with the same result.
- **Honest exit status.** Non-zero on any failure, with a message that states
  what failed and how to fix it.
- **Fast enough for the gate.** `make verify-fast` runs at every agent stop
  with a ten-minute limit (fifteen where GNU `timeout` is not installed).
  Keep slow suites in `test-functional`.
- **No secrets.** Targets read configuration from the environment; they never
  print it.
- **Logic lives here, not in workflow files.** CI calls the same targets, so
  a green local run and a green CI run mean the same thing.

Changing the `Makefile` or anything under `scripts/dev/` changes what every
gate means; code owners review it (`.github/CODEOWNERS`).
