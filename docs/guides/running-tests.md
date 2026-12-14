# Running tests

Every test run goes through `make`, so agents, hooks and CI execute the same
thing. What the targets resolve to is decided by the
[command contract](command-contract.md). What to test and how to write tests
is in the [testing standard](../standards/testing.md).

## Commands

| Goal | Command |
|------|---------|
| Unit tests | `make test` |
| One file, directory or filter | `make test ARGS="<path or filter>"` |
| Functional (end-to-end) tests | `make test-functional` |
| Unit and functional tests | `make test-all` |
| Format check, lint, type check, unit tests | `make verify-fast` |
| The full gate: the above plus agent-configuration and docs checks | `make verify` |

## What runs for each stack

The stack is detected from files at the repository root. A repository with
several stacks runs the task for each. An executable override in
`scripts/dev/tasks/` replaces detection for that task.

| Stack | Detected by | `make test` | `make test-functional` |
|-------|-------------|-------------|------------------------|
| Node | `package.json` | The first package script that exists of `test:unit`, `test`, run with the package manager chosen by the lockfile | The first of `test:functional`, `test:e2e`, `test:integration` |
| Python | `pyproject.toml`, `requirements.txt` or `setup.py` | `pytest`, excluding `tests/functional` when that directory exists; run through `uv run` or `poetry run` when the matching lockfile and tool are present | `pytest tests/functional`; skipped when the directory does not exist |
| Go | `go.mod` | `go test ./...` | `go test -tags=functional ./...` (functional tests carry the `functional` build tag) |
| Rust | `Cargo.toml` | `cargo test` | `cargo test --test functional`; skipped unless `tests/functional.rs` or `tests/functional/` exists |

## Narrowing a run

`ARGS` is passed to the test runner:

| Stack | `make test ARGS="..."` becomes |
|-------|--------------------------------|
| Node | `<package manager> run <script> -- <ARGS>` |
| Python | `pytest <ARGS>` (the `tests/functional` exclusion is dropped, so name what you want) |
| Go | `go test <ARGS>`, for example `ARGS="./internal/orders/... -run TestRefund"` |
| Rust | `cargo test <ARGS>` |

For functional tests, `ARGS` is forwarded for Node and Python. The Go and
Rust functional tasks run the whole functional suite; narrow those with an
override script.

While iterating, run the narrowest set that covers the change. Run the whole
suite once before reporting.

## Reading the result

1. Read the summary line first: passed, failed, skipped.
2. For each failure, read the assertion and the first stack frame inside this
   repository, then decide whether the code or the test is wrong before
   editing either.
3. A failure that predates your change is still reported, as pre-existing,
   with the evidence.
4. A test that fails only sometimes is a defect. Diagnose the timing or
   ordering assumption with the `diagnose-failure` skill; do not re-run until
   it passes.

## SKIP is not a pass

When no stack is detected and no override exists, a task prints
`SKIP: nothing to run` and exits 0, so a new repository is not red before it
has code. In a repository with source code that is a gap in the contract:
report it. Set `CONTRACT_STRICT=1` to turn the skip into a failure (exit
status 3). CI reads it from the repository variable of the same name; set that
variable to `1` as soon as the stack is wired.

A stack can also skip one task while running others, for example Python
without `tests/functional`. The log line says which and why.

## Functional tests

Functional tests exercise the running system the way a user or client does
and assert on what that user or client can observe. They are slower than unit
tests and usually need services.

<!-- ADOPT: how to start the system under test and its services for a
functional run, how to seed and reset data, and where the runner saves
artefacts (logs, screenshots, traces). See "Services" in local-setup.md. -->

Conventions:

- A change to behaviour a user or client can observe ships with a functional
  test for it.
- Layout follows the table above: `tests/functional/` for Python and Rust, the
  `functional` build tag for Go, a `test:functional` package script for Node.
- Classify a failure before acting: product defect, outdated test,
  environment problem, or flaky test. Only the first two change code or tests.

## Where tests run automatically

| Where | What runs | When |
|-------|-----------|------|
| Stop gate (`.claude/hooks/stop-gate.sh`, `.github/hooks/scripts/agent-stop.sh`) | `make verify-fast` | When an agent tries to finish after changing the working tree. A failure sends the agent back to work; after three consecutive failures the gate lets it stop with a visible message |
| Post-edit hooks | Format and lint of the edited file only | After each file edit |
| CI (`.github/workflows/ci.yml`) | `make verify`, `make security-scan`, then `make test-functional` in a second job | Every pull request and every push to `main` |

The stop gate is skipped for sessions that changed nothing. Its log is at
`.claude/scratch/gate/<session>.log`. Details:
[hook blocked runbook](../runbooks/hook-blocked.md).

## Rules

- New behaviour needs a new test that was seen to fail first.
- Skipping, deleting or loosening a test to get a green run needs a human
  decision. The flaky-test policy is in the
  [testing standard](../standards/testing.md).
- Say "tests pass" only for a run you just made and read.
