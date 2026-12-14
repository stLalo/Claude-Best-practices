---
name: run-tests
description: Runs the unit test suite, or a narrowed part of it, and interprets the results. Use after changing code, while iterating on a fix, before committing, or when asked to run, check or re-run tests.
argument-hint: "[path, test name or filter]"
allowed-tools: Bash(make *), Bash(scripts/dev/run.sh *), Read, Grep, Glob
---

# Run the tests

Background, test levels and conventions: `docs/guides/running-tests.md` and
`docs/standards/testing.md`.

## Commands

| Goal | Command |
|------|---------|
| Whole unit suite | `make test` |
| One file, directory or filter | `make test ARGS="<path or filter>"` |
| Functional (end-to-end) tests | `make test-functional` |
| Everything | `make test-all` |
| Lint, types and tests together | `make verify-fast` |

If arguments were given to this skill, run `make test ARGS="$ARGUMENTS"`.
Otherwise, while iterating, run the narrowest set that covers your change,
then the whole suite once before you report.

## Reading the result

1. Read the summary line first: counts of passed, failed and skipped.
2. For each failure, read the assertion message and the first frame inside
   this repository. Decide whether the code or the test is wrong before
   editing either.
3. A failure you did not cause still matters. Read the test and the recent
   history of the code it covers (`git log -p -- <path>`) to decide whether
   it predates your change, and report it as pre-existing if so.
4. A test that fails only sometimes is a defect in the test or the code. Use
   `/diagnose-failure`; do not re-run until it passes.
5. `SKIP: nothing to run` means the command contract has no test task for
   this repository. Report it as a gap; it is not a pass.

## Rules

- Never skip, delete or loosen a test to get a green run. That needs a human
  decision.
- New behaviour needs a new test that you have seen fail first.

## Report

Give the exact command, the pass/fail/skip counts, and for each failure the
test name, the assertion and your reading of the cause. Say "tests pass" only
for a run you just made and read.
