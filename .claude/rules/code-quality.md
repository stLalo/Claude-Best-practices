---
paths:
  - "**/*.ts"
  - "**/*.tsx"
  - "**/*.js"
  - "**/*.jsx"
  - "**/*.mjs"
  - "**/*.cjs"
  - "**/*.py"
  - "**/*.go"
  - "**/*.rs"
  - "**/*.java"
  - "**/*.kt"
  - "**/*.cs"
  - "**/*.rb"
  - "**/*.php"
  - "**/*.swift"
  - "**/*.c"
  - "**/*.h"
  - "**/*.cpp"
---

# Code quality

Principles and the checks behind them: `docs/golden-principles.md`.

- Read the surrounding module before editing and match its naming, structure,
  error style and test style. Consistency with the file beats personal taste.
- Make the smallest change that fully solves the task. Refactors that the task
  does not need go in a separate change.
- Validate data where it enters the system (HTTP handlers, CLI arguments, queue
  consumers, file and environment reads), convert it to typed values there, and
  trust those types inside.
- Handle every error deliberately: recover, add context and re-raise, or let it
  propagate. An empty catch block, or returning a default that hides a failure,
  is a bug. Error messages say what failed, with which input, and what the
  caller can do.
- Reuse before writing: search for an existing helper (Grep for the verb and
  the noun) and extend it rather than adding a near-duplicate.
- Add a dependency only when the plan or the user calls for it. Record why in
  the pull request; pin the version through the package manager.
- Keep functions focused and files small enough to read in one sitting. When a
  file grows past roughly 400 lines, split it along a real seam.
- Log events with structured fields. Never log secrets, tokens, credentials or
  personal data.
- Generated files are regenerated, not edited. Change the generator or source.
