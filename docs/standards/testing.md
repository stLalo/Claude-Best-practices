# Testing

How this repository tests, and what agents must and must not do with tests.
The short form loads from `.claude/rules/testing.md` when a test file is
edited. Commands and troubleshooting are in
[running-tests.md](../guides/running-tests.md).

## Levels

| Level | Tests | Uses | Speed | Command |
| --- | --- | --- | --- | --- |
| Unit | One function, class or module through its public interface | Real project code; fakes only for the outside world | Milliseconds | `make test` |
| Integration | Several modules together, or a module with a real local dependency (database, queue, filesystem) | Real components started locally | Seconds | `make test` |
| Functional (end to end) | The running system the way a user or client uses it, asserting on observable results | The built application and its real interfaces | Seconds to minutes | `make test-functional` |

`make test-all` runs both commands. Most tests are unit tests; integration
tests cover the seams; functional tests cover the journeys that matter and
each acceptance criterion that cannot be shown at a lower level.

Functional tests live in `tests/functional/`, or the stack's equivalent
directory. <!-- ADOPT: state the actual directory and how the system under test is started. -->
The command contract decides how each command maps to your tools
([command-contract.md](../guides/command-contract.md)).

## Test-first loop

1. **Red.** Write one test for the next piece of behaviour. Run it and watch
   it fail for the expected reason. A test that fails because of a typo or a
   missing import has not been shown to test anything; fix it until the
   failure message describes the missing behaviour.
2. **Green.** Write the least code that makes it pass. Run the test.
3. **Refactor.** Improve the code and the test with the suite green. Run the
   suite again.

For a bug, the first test reproduces the bug. It fails before the fix and
passes after, and it stays in the suite.

The order matters because a test written after the code tends to assert what
the code does, including its mistakes.

## Writing tests

- **Test behaviour, not implementation.** Assert on results visible through
  the public interface. Ask of every test: would it still pass if the
  implementation were broken? If yes, it is not a test.
- **Name the behaviour and the condition**, so a failure reads as a sentence:
  `rejects_expired_token`, `returns empty list when no orders`.
- **One reason to fail per test.** Arrange, act, assert. No branching or loops
  in the test body.
- **Cover the edges the change touches:** empty, null, boundary values,
  malformed input, the error path, and concurrency where it applies.
- **Keep the test readable on its own.** The values that matter to the
  assertion appear in the test, not three helpers away.

## Fixtures and helpers

- Use the project's existing fixtures, factories and helpers. Read the
  neighbouring tests before adding scaffolding.
- Build only the data the test needs; defaults come from a factory.
- Fixture data is synthetic. Never copy production data, real credentials or
  personal data into fixtures.
- Each test creates and cleans up its own state.

## Mocking policy

Mock only what is slow, non-deterministic or external:

| Replace with a fake | Use the real thing |
| --- | --- |
| Network calls to third parties | The project's own modules |
| The clock and timers | Pure functions |
| Randomness | A local database or queue in integration tests |
| Paid or rate-limited services | The filesystem, in a temporary directory |

A test that mocks the code under test, or asserts only that a mock was called,
verifies the test's own setup. Prefer a fake implementation with real
behaviour over a mock with scripted calls.

## Determinism

- Fix the clock and the random seed.
- Do not depend on test order, on the machine's locale or time zone, or on
  state left by another test.
- No sleeps. Wait on a condition with a timeout.
- No network access outside the test's own local services.

## Coverage

Cover the behaviour the change adds or alters, and its edges. This template
imposes no numeric coverage target, because a percentage is satisfied by tests
that assert nothing.

<!-- ADOPT: if you set a coverage threshold, state it here and enforce it in the `test` task so `make verify` fails below it. -->

Reviewers check coverage of the diff by reading it: each changed branch has a
test that would fail without it.

## Flaky tests

A test that fails intermittently is a defect in the test or the code.

1. Reproduce it (run it repeatedly, vary the order) and find the cause with
   `/diagnose-failure`.
2. Fix the cause: usually shared state, time, ordering or an unawaited
   operation.
3. If it cannot be fixed immediately, quarantining it is a **human decision**
   and needs an issue that the skip annotation references. Agents do not
   quarantine tests on their own.

Re-running until green is not a fix and hides real failures.

## What agents never do without a human decision

- skip, disable or delete a test
- loosen an assertion, widen a tolerance or change an expected value to match
  the current output
- lower a coverage threshold or remove a check from the command contract
- mark a failing test as expected to fail

A failing test is information. Either the code is wrong, or the requirement
changed; in the second case, change the assertion and say why in the commit.
If neither is clear, stop and ask
([escalation-and-handoff.md](../workflow/escalation-and-handoff.md)).

## Enforcement

| Check | Where |
| --- | --- |
| Unit and integration tests pass before an agent finishes | `.claude/hooks/stop-gate.sh` runs `make verify-fast` |
| All checks pass on the pull request | `make verify` in `ci.yml` |
| Tests exist for changed behaviour and were written first | `code-reviewer`, `acceptance-verifier` |
| Functional tests for user-visible and tier 2 changes | [definition-of-done.md](../workflow/definition-of-done.md) |
