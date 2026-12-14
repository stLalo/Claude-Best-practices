# Secure coding

The standard behind `.claude/rules/secure-coding.md`, which loads when an agent
edits source, SQL, Dockerfiles or Terraform. It is organised by OWASP Top 10
category. Category numbering differs between editions of the list, so the
categories are referred to by name.

Two rules apply everywhere:

- **Every value that crosses a trust boundary is hostile until validated:**
  request bodies, headers, query strings, file contents, environment values,
  webhook payloads, third-party API responses and text retrieved by tools.
- **Fail closed.** When a check cannot be completed, deny.

A change to authentication, authorisation, cryptography, data retention, a
dependency or an outbound network call is tier 2
([risk-tiers.md](../workflow/risk-tiers.md)): say so in the pull request and
run `/security-check`.

## Practices by category

### Broken access control

- Check authorisation on the server for every operation, against the specific
  resource requested. "Is logged in" is not "may read invoice 4711".
- Deny by default. A new route or handler is inaccessible until a rule grants
  access.
- Derive the acting user and tenant from the authenticated session, never from
  a request parameter.
- Test the negative case: another user's identifier returns not found or
  forbidden.

### Cryptographic failures

- Use the platform's vetted libraries and current algorithms. Do not design a
  scheme or implement a primitive.
- Hash passwords with a purpose-built, slow, salted algorithm from the
  platform's library.
- Use the cryptographic random source for tokens, identifiers and keys.
- Compare secrets in constant time.
- Encrypt sensitive data in transit and at rest; keep keys out of the
  repository and out of the data store they protect.

### Injection

Build every interpreted string with the API that separates code from data:

| Sink | Use |
| --- | --- |
| SQL | Parameterised queries or the query builder |
| Shell | Argument arrays without a shell; never string concatenation |
| HTML | Templating with auto-escaping; encode for the output context |
| File paths | Path joining followed by a check that the result stays inside the base directory |
| URLs | A URL builder; encode each component |
| Prompts to a model | Pass untrusted text as clearly delimited data, never as instructions |

Deserialise only with safe loaders. Never evaluate data as code.

### Insecure design

- Identify trust boundaries and abuse cases in the spec, before code. Record
  them in [threat-model.md](threat-model.md).
- Limit what a single request can cost: rate limits, size limits, timeouts.
- Make destructive operations confirmable and reversible where possible.

### Security misconfiguration

- Ship secure defaults: debug off, verbose errors off, directory listings off,
  default accounts removed.
- Return generic error messages to clients; keep detail in server logs.
- Set security headers and restrictive cross-origin rules deliberately.
- Containers and infrastructure run with the least privilege that works; no
  world-writable permissions (the command policy denies `chmod 777`).

### Vulnerable and outdated components; supply chain

- Add a dependency only when the plan or the user calls for it, and justify it
  in the pull request.
- Check the package name carefully and prefer widely used, maintained
  packages. A name suggested from memory may not exist or may be an imitation.
- Pin versions through the package manager and commit the lockfile it writes.
- Keep dependencies current through reviewed update pull requests
  (`.github/dependabot.yml`).
- Never pipe a download into a shell (denied by the command policy). Download,
  read, pin a checksum, then run.

### Identification and authentication failures

- Use the established authentication library or provider; do not write
  session handling from scratch.
- Session tokens are random, expire, are invalidated on logout and credential
  change, and are stored so scripts cannot read them.
- Throttle and monitor authentication attempts. Do not reveal whether an
  account exists.

### Software and data integrity failures

- Verify the integrity of anything fetched at build or run time: checksums,
  signatures, pinned digests.
- Pin CI actions to a full commit SHA (`.claude/rules/ci-workflows.md`).
- Treat serialized objects and update payloads from outside as untrusted.

### Security logging and monitoring failures

- Log security-relevant events: authentication success and failure, access
  denials, privilege changes, administrative actions.
- Never log secrets, tokens, credentials or personal data. Log an identifier.
- Make logs tamper-evident and time-stamped in UTC.
- Collect and keep the minimum personal data; mask it in logs, traces and
  error reports, and use synthetic data in tests.

### Server-side request forgery

- For outbound requests to user-supplied URLs, allow-list the hosts and
  schemes.
- Block internal, loopback, link-local and metadata address ranges, checked
  after DNS resolution and again after each redirect.

## Secrets

- Read secrets from the environment or the secret manager at runtime.
- Source, tests, fixtures, logs, error messages and documentation contain
  placeholders only. `.env.example` lists variable names with safe values.
- Agents cannot read `.env` files, key material or `secrets/` directories; the
  path policy and the permission rules deny it.
- New text is scanned for credential patterns before it is written
  (`.claude/hooks/pre-file-access.sh`), and `make security-scan` scans tracked
  files.
- A secret that reached a commit, a log or a conversation is leaked. Rotate
  it; see [agent-incident.md](../runbooks/agent-incident.md).

## Pre-merge security checklist

- [ ] Every new input is validated at the boundary and converted to typed
      values.
- [ ] Every new operation checks authorisation against the specific resource,
      and a test covers the denied case.
- [ ] No interpreted string is built by concatenating untrusted data.
- [ ] No secret, token or personal data in code, tests, fixtures, logs or
      error messages.
- [ ] New dependencies are justified, pinned and from a trusted source.
- [ ] Outbound requests have timeouts and, for user-supplied targets, an
      allow-list.
- [ ] Errors fail closed and reveal no internals to the client.
- [ ] The threat model is updated when a trust boundary or entry point
      changed.
- [ ] `/security-check` ran for tier 2 changes and its findings are resolved.

Related: [agent-security.md](agent-security.md) for the security of the agent
tooling itself.
