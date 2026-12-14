---
# GENERATED from .claude/rules/testing.md - edit that file, then run: make sync-agent-config
applyTo: "**/*.test.*,**/*.spec.*,**/*_test.*,**/test_*.py,**/tests/**,**/test/**,**/__tests__/**,**/e2e/**,**/functional/**"
---

# Tests

Strategy, levels and fixtures: `docs/standards/testing.md`.

- Write the test first for any behaviour change, run it, and see it fail for
  the expected reason before writing the implementation. For a bug, the first
  test reproduces the bug.
- Test behaviour through the public interface. A test that would still pass
  with the implementation broken is not a test; check by reasoning about what
  it asserts.
- Name each test for the behaviour and condition it covers, so a failure reads
  as a sentence: `rejects_expired_token`, `returns empty list when no orders`.
- One reason to fail per test. Arrange, act, assert; no logic or branching in
  the test body.
- Cover the edges the change touches: empty, null, boundary values, malformed
  input, the error path, and concurrency where it applies.
- Use the project's existing fixtures, factories and helpers. Read the
  neighbouring tests before adding new scaffolding.
- Mock only what is slow, non-deterministic or external (network, clock,
  randomness, third-party services). Use real implementations of the project's
  own code.
- Keep tests deterministic: fixed clocks and seeds, no reliance on ordering,
  no sleeps, no shared mutable state between tests.
- A failing test is information. Fix the code or, when the requirement
  changed, change the assertion and say why in the commit. Skipping, deleting
  or loosening a test to get a green run requires a human decision.
- Functional tests exercise the running system the way a user or client does
  and assert on observable results. They live in the functional test directory
  and run with `make test-functional`.
