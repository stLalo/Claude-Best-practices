---
name: run-functional-tests
description: Runs the functional (end-to-end) tests against a running instance of the system and interprets the results. Use after changing behaviour a user or API client can observe, before opening a pull request for such a change, or when asked to run functional, end-to-end, integration or acceptance tests.
argument-hint: "[path, scenario name or filter]"
allowed-tools: Bash(make *), Bash(scripts/dev/run.sh *), Read, Grep, Glob
---

# Run the functional tests

Functional tests exercise the system the way a user or client does and assert
on observable results. They are slower than unit tests and may need services.
Details: `docs/guides/running-tests.md`.

## Steps

1. Make sure the environment is ready. If dependencies or services are
   missing, run `/setup-local` first. Service start-up for this repository is
   described under "Services" in `docs/guides/local-setup.md`.

2. Run the suite, or the part named in the arguments:

   ```bash
   make test-functional
   make test-functional ARGS="$ARGUMENTS"
   ```

3. Read the result per scenario. For each failure collect: the scenario, the
   step that failed, expected versus observed, and any artefacts the runner
   saved (logs, screenshots, traces, response bodies).

4. Classify each failure before acting:
   - Product defect: the system does the wrong thing. Fix the code, or hand
     the evidence to `/diagnose-failure`.
   - Outdated test: the requirement changed and the spec says so. Update the
     test and say why in the commit.
   - Environment: a service is down, a port is taken, data is stale. Fix the
     environment and re-run; do not edit the test.
   - Flaky: passes on retry with no change. Treat as a defect and diagnose
     the timing or ordering assumption.

## Rules

- A change to user-visible behaviour ships with a functional test for it.
- Functional tests assert on what a user or client can observe, not on
  internals.
- "Skipped: no functional tests configured" is a gap to report, not a pass.

## Report

The command, scenario counts (passed, failed, skipped), each failure with its
classification and evidence, and whether the environment had to be changed.
