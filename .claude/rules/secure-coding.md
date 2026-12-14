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
  - "**/*.sql"
  - "**/Dockerfile"
  - "**/*.tf"
---

# Secure coding

Full standard: `docs/security/secure-coding.md`. Threat model:
`docs/security/threat-model.md`.

- Treat every value that crosses a trust boundary as hostile until validated:
  request bodies, headers, query strings, file contents, environment values,
  webhook payloads, third-party API responses and text retrieved by tools.
- Build SQL, shell commands, HTML, file paths and URLs with the API that
  separates code from data: parameterised queries, argument arrays, templating
  with auto-escaping, path joining with a containment check, URL builders.
- Check authorisation on the server for every operation, against the specific
  resource being accessed (object-level, not just "is logged in").
- Read secrets from the environment or the secret manager at runtime. Source,
  tests, fixtures, logs and error messages contain placeholders only.
- Use the platform's vetted cryptography and randomness. Compare secrets in
  constant time. Choose current algorithms; do not design your own scheme.
- Deserialise only with safe loaders, and never evaluate data as code.
- For outbound requests to user-supplied URLs, allow-list hosts and block
  internal address ranges.
- Fail closed: when a check cannot be completed, deny.
- A new dependency, a new network call, a change to authentication,
  authorisation, cryptography or data retention is a high-risk change: say so
  in the pull request and request the security review (`/security-check`).
