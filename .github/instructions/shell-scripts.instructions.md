---
# GENERATED from .claude/rules/shell-scripts.md - edit that file, then run: make sync-agent-config
applyTo: "**/*.sh,Makefile"
---

# Shell scripts and the Makefile

The command contract is described in `docs/guides/command-contract.md`.

- Start scripts with `#!/usr/bin/env bash` and `set -euo pipefail`. Hook
  scripts that must always produce a verdict use `set -uo pipefail` and handle
  failures explicitly.
- Quote every expansion (`"$var"`, `"$@"`). Use arrays for argument lists.
- Scripts are non-interactive and safe to run twice. They print what they are
  doing to stderr and exit non-zero with a message that states the fix.
- Agents, hooks and CI call `make <target>`. Stack-specific commands live
  behind the contract in `scripts/dev/run.sh` or `scripts/dev/tasks/`, so the
  agent configuration never names a package manager.
- Mark new scripts executable (`chmod +x`); `make agent-config-check` verifies
  the scripts the hooks call.
