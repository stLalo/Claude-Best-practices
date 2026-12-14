# 0003. Stack-agnostic command contract

- Status: accepted
- Date: 2026-12-14
- Deciders: repository maintainers

## Context and problem statement

This repository is a template for projects in any language. Skills, hooks and
CI all need to set up the project, format, lint, type-check, test and build
it. If each of them names a concrete tool (`npm test`, `pytest`, `cargo
test`), every adopting repository must edit dozens of files, and the copies
will disagree. How do agents, hooks and CI run project commands without
knowing the stack?

## Decision drivers

- An adopting repository should change one place to fit its stack.
- Agents, hooks and CI must run exactly the same checks, or "passes locally"
  and "passes in CI" diverge.
- The entry point must exist on any developer machine and CI runner.
- A missing step must be visible, not silently treated as success.

## Considered options

1. Name the stack's tools directly in skills, hooks and workflows.
2. Use a task runner that needs installing (for example a language-specific
   runner).
3. A fixed set of `make` targets backed by a dispatcher script.

## Decision outcome

Chosen option: **a fixed set of `make` targets backed by
`scripts/dev/run.sh`**, because `make` is present almost everywhere, the
target names are stable, and the stack knowledge sits in one script.

The contract:

| Target | Purpose |
| --- | --- |
| `make setup` | Install dependencies; create `.env` from `.env.example` when missing |
| `make format` | Format the code |
| `make lint` | Lint |
| `make typecheck` | Static type check |
| `make test` | Unit and integration tests |
| `make test-functional` | Functional (end-to-end) tests |
| `make build` | Build |
| `make verify-fast` | Format check, lint, type check, unit tests; used by the stop gate |
| `make verify` | `verify-fast` plus the agent configuration and documentation checks; used by CI |

`scripts/dev/run.sh <task>` resolves each task in this order: an override
script at `scripts/dev/tasks/<task>.sh`; otherwise the stack it detects at the
repository root (Node, Python, Go, Rust); otherwise it prints `SKIP` and
succeeds, or fails when `CONTRACT_STRICT=1`.

### Consequences

- Good: agent configuration never names a package manager, so it is portable
  between repositories.
- Good: one command means the same thing for a person, an agent, a hook and
  CI.
- Good: adopting the template means writing override scripts, not editing
  skills.
- Bad: stack detection is heuristic; unusual layouts and monorepos need
  override scripts.
- Bad: a `SKIP` result passes by default, so an unconfigured repository looks
  green. Set `CONTRACT_STRICT=1` in CI once the contract is filled in.
- Bad: `make` on Windows needs a compatible shell.

### Confirmation

`ci.yml` runs `make verify` on every pull request. The stop gate
(`.claude/hooks/policy/verify-gate.sh`) runs `make verify-fast`. Reviewers
reject skills, hooks or workflows that call a stack tool directly instead of a
contract target (`.claude/rules/shell-scripts.md`,
`.claude/rules/ci-workflows.md`).

## Pros and cons of the options

### Name the tools directly

- Good, because it is explicit and needs no indirection.
- Bad, because every skill, hook and workflow is stack-specific and must be
  rewritten on adoption.
- Bad, because the commands drift apart across files.

### A task runner that needs installing

- Good, because such runners have better syntax and cross-platform support.
- Bad, because it is one more thing to install before anything works,
  including in agent sandboxes and cloud sessions.

### `make` targets and a dispatcher

- Good, because it works on a fresh machine and in every CI runner.
- Good, because overrides are plain shell scripts.
- Bad, because of the heuristics and the `SKIP` default noted above.

## More information

- How to fill in the contract for your stack:
  [command-contract.md](../guides/command-contract.md) and
  [adopting-this-template.md](../guides/adopting-this-template.md).
- The targets are defined in the root `Makefile`.
- Revisit if the template is narrowed to a single stack.
