---
name: diagnose-failure
description: Systematic root-cause analysis for a failing test, build, CI job, hook or runtime error. Use before proposing any fix when the cause is not proven, when a fix attempt did not work, when a failure is intermittent, or when CI fails but local runs pass.
argument-hint: "[failing command, test name or CI run id]"
---

# Diagnose a failure

Find the cause first. A fix aimed at a symptom leaves the defect in place and
adds a second one.

Failure to diagnose: $ARGUMENTS

## 1. Capture the evidence

Run the failing command and keep its full output. For CI:

```bash
gh run view <run-id> --log-failed
```

Read the whole error and the stack trace from the bottom up. Write down what
the message literally says before interpreting it.

## 2. Reproduce and reduce

Make it fail on demand with the narrowest command
(`make test ARGS="<one test>"`). If it fails only sometimes, find what varies:
order, time, shared state, network, parallelism. If it fails only in CI,
compare versions, environment variables, clean versus cached state and
operating system.

## 3. Find what changed

```bash
git log --oneline -15 -- <affected paths>
git diff <last good ref>..HEAD -- <affected paths>
```

Check dependency, configuration and environment changes as well as code.

## 4. Trace to the origin

Follow the bad value or state backwards from where the failure shows to
where it first appears. Compare with a similar path that works and list the
differences.

## 5. One hypothesis at a time

State it: "X because Y; if true, Z will be observable." Test it with the
smallest possible experiment. If it is wrong, drop it and form the next one
from the new evidence; do not stack fixes.

## 6. Fix at the cause

Write a failing test that reproduces the defect, make the smallest change at
the root cause, then run the reproduction and `make verify-fast`. Remove
temporary diagnostics.

For a hard or long investigation, delegate to the `debugger` agent with the
exact failing command, its output and what you have already ruled out.

## Stop and ask

After three failed hypotheses or three fixes that did not hold, stop. Report
what you know, what you ruled out and what you suspect about the design or
the environment. A human decides the next step.

## Never

Skip, delete or loosen the failing test; catch and ignore the error; raise a
timeout without evidence that time is the cause; or re-run until green.

## Report

Symptom, root cause with `path:line`, the evidence that confirms it, what was
ruled out, the fix and the test that guards it, and verification results.
