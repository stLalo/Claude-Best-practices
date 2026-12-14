---
name: setup-local
description: Sets up this repository on a fresh machine or container so it can build, lint and test, then proves the setup works. Use when starting in a new clone, worktree or cloud session, when dependencies or tools are missing, or when commands fail with "not found" or missing-module errors.
allowed-tools: Bash(make *), Bash(scripts/dev/run.sh *), Read, Grep, Glob
---

# Set up the repository locally

Guide with background and troubleshooting: `docs/guides/local-setup.md`.

## Steps

1. Check the toolchain:

   ```bash
   make doctor
   ```

   If a required tool is missing, stop and report which one and the install
   hint that `doctor` printed. Installing system packages is the human's
   decision unless they asked you to.

2. Install dependencies and prepare the environment:

   ```bash
   make setup
   ```

   This installs dependencies for every stack detected at the repository root
   and creates `.env` from `.env.example` when it is missing. Agents do not
   read or edit `.env`; if a value is needed, tell the human which variable
   to set.

3. Prove the setup works:

   ```bash
   make verify-fast
   ```

4. If the project has services the functional tests need (database, queue,
   emulator), follow "Services" in `docs/guides/local-setup.md`, then run
   `make test-functional`.

## Reading the result

- `SKIP: nothing to run` for a task means no stack was detected and no
  override exists in `scripts/dev/tasks/`. In a repository with source code
  that is a setup gap: report it, and see `docs/guides/command-contract.md`.
- A failure in step 3 on a clean checkout is a pre-existing problem. Report
  the failing command and its output before changing anything.

## Report

State each command you ran and whether it passed, the tools that are missing
or outdated, and anything the human must do by hand (secrets, service
credentials, system packages).
