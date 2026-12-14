# Coding standards

Language-neutral standards for all source code in this repository. The short
form loads automatically from `.claude/rules/code-quality.md` when an agent
edits source; this page gives the reasoning and the detail. Per-language
specifics are at the end and are filled in by the adopting repository.

The first rule outranks the rest: **read the surrounding module and match
it.** Consistency within a file beats any preference stated here.

## Scope of a change

- Make the smallest change that fully solves the task. A refactor the task
  does not need goes in its own change, so each diff has one purpose and can
  be reverted alone.
- Search for an existing helper before writing one (search for the verb and
  the noun). Extend it instead of adding a near-duplicate.
- Regenerate generated files; change the generator or the source, never the
  output.

## Naming

- Name things for what they mean in the domain, not for their type or
  implementation: `overdueInvoices`, not `list2` or `filteredArr`.
- Use the vocabulary already in the module. If the code says `customer`, do
  not introduce `client` for the same thing.
- Booleans read as assertions (`isActive`, `hasAccess`). Functions that act
  are verbs; functions that return a value say what they return.
- Avoid abbreviations that are not already established in the codebase.
- A name that needs a comment to explain it is the wrong name.

## Functions and files

- A function does one thing at one level of abstraction. If describing it
  needs "and", split it.
- Prefer parameters and return values to hidden inputs and outputs (globals,
  mutation of arguments, ambient state).
- Keep files small enough to read in one sitting. When a file passes roughly
  400 lines, split it along a real seam: a separable responsibility, not an
  arbitrary cut.
- Delete code that is no longer used. Version control keeps it.

## Errors

- Handle every error deliberately: recover, add context and re-raise, or let
  it propagate. An empty catch block or a default value that hides a failure
  is a bug.
- Error messages state what failed, with which input, and what the caller can
  do: `cannot parse config "app.toml": line 12: expected string for "port"`.
- Fail early at the point the problem is detected, not later where the cause
  is lost.
- Do not use exceptions or error returns for ordinary control flow.
- Never put secrets, tokens or personal data in an error message.

## Boundaries and validation

- Validate data where it enters the system: HTTP handlers, CLI arguments,
  queue consumers, file reads and environment reads.
- Convert it to typed values at that boundary, then trust the types inside.
  Re-validating everywhere hides where the real check is.
- Treat responses from other services as input to validate, not as trusted
  values. See [secure-coding.md](../security/secure-coding.md).

## Dependencies

- Add a dependency only when the plan or the user calls for it. A new or
  upgraded dependency makes the change tier 2
  ([risk-tiers.md](../workflow/risk-tiers.md)).
- State in the pull request why it is needed and what was considered instead.
- Pin the version through the package manager and commit the lockfile it
  writes. Lockfiles are never edited by hand; the path policy denies it.
- Prefer the standard library and existing dependencies.

## Logging and observability

- Log events with structured fields (key and value), not sentences with
  values interpolated into them.
- Choose levels consistently: error for failures that need attention, warning
  for recoverable anomalies, info for significant state changes, debug for
  diagnosis.
- Never log secrets, tokens, credentials or personal data. Log an identifier
  instead of the record.
- Remove temporary debug output before the change is reviewed.

## Configuration

- Read configuration from the environment or a configuration file at startup,
  validate it once, and pass typed values inward.
- Every variable the code reads is listed in `.env.example` with a safe
  placeholder. Real values are provisioned by a human; agents cannot read
  `.env` files.
- No environment-specific values (hosts, account identifiers) in source.

## Concurrency

- Prefer immutable data and message passing to shared mutable state.
- When state is shared, name the lock or owner that protects it in a comment
  at the declaration.
- Make operations that can be retried idempotent.
- Set a timeout on every network call and every wait.
- Test concurrent code deterministically; a sleep is not synchronisation.

## Performance

- Write the clear version first. Optimise when a measurement shows a problem,
  and keep the measurement with the change.
- Watch for the common avoidable costs: a query inside a loop, unbounded
  result sets, repeated work that could be done once, and loading a whole
  file or table to use a small part of it.
- Bound everything that grows with input: page sizes, batch sizes, retries,
  queue lengths.

## Per-language specifics

<!-- ADOPT: for each language in the repository, record only what the formatter and linter do not already enforce. Delete the sections that do not apply. -->

### TypeScript and JavaScript

<!-- ADOPT: module system, strictness flags, preferred error type, async conventions, framework idioms. -->

### Python

<!-- ADOPT: supported versions, typing policy, exception hierarchy, packaging layout. -->

### Go

<!-- ADOPT: package layout, error wrapping convention, context propagation rules. -->

### Other

<!-- ADOPT: add a section per additional language. -->

Formatting and lint rules are not listed here on purpose: the tools are the
source of truth, and `make format` and `make lint` apply them. Related:
[code-comments.md](code-comments.md), [testing.md](testing.md),
[golden-principles.md](../golden-principles.md).
