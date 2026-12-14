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
  - "**/*.sh"
---

# Code comments

Full standard and rationale: `docs/standards/code-comments.md`.

Write a comment only when it tells the reader something the code cannot: why a
constraint exists, an invariant that must hold, a workaround and the bug it
works around, or behaviour that would surprise a competent reader. If removing
the comment would not confuse a future reader, leave it out. If code needs a
comment to explain what it does, simplify the code or rename things first.

- Describe the code as it is, in the present tense. The history of a change
  ("added", "changed to", "fixed", "as requested", ticket narration) goes in the
  commit message, not in the source.
- Write complete code. A comment standing in for code that was left out
  ("rest of the function", "existing code here") makes the file wrong; the
  post-edit hook blocks it.
- Delete dead code. Version control keeps the history; commented-out code only
  hides which version is real.
- Track unfinished work: `TODO(#123): what remains and why it is deferred`. A
  TODO carries an issue reference, never a person's name.
- Give every exported function, class and module a doc comment in the
  language's standard format (docstring, JSDoc/TSDoc, GoDoc, rustdoc, Javadoc):
  one summary sentence, then parameters, return value, errors raised and side
  effects where they are not obvious from the signature. Private helpers need
  one only when their purpose is not evident from the name.
- When you change behaviour, update the comments and doc comments that describe
  it in the same edit. A comment that contradicts the code is a defect.
- Authorship and tool attribution live in git metadata. Keep them out of
  comments.
- Write comments as prose: full sentences, capitalised, punctuated.

Example of a comment that earns its place:

```
// The upstream API returns 200 with an empty body on quota exhaustion, so a
// missing payload is treated as a rate limit and retried, not as "no results".
```
