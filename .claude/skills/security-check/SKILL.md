---
name: security-check
description: Runs this repository's security review on the current change - secret scan, dependency and configuration checks, and an independent review by the security-reviewer agent against the project's threat model. Use for tier 2 changes, before merging anything that touches authentication, authorisation, input handling, cryptography, dependencies, CI workflows, hooks or MCP configuration, and when asked for a security review.
argument-hint: "[base ref, default: the default branch]"
---

# Security check

Standards: `docs/security/secure-coding.md`. Threat model:
`docs/security/threat-model.md`. Harness security:
`docs/security/agent-security.md`.

## 1. Scope

Diff the branch against the base (`$ARGUMENTS`, or the default branch) and
list what the change adds: entry points, data stored or sent, privileges
used, dependencies, configuration.

## 2. Deterministic checks

```bash
make security-scan
```

This scans for committed secrets. Then, for the files in the diff:

- Dependencies: every added or upgraded package is intended, pinned through
  the lockfile by the package manager, and comes from the expected registry.
  Run the stack's audit command if the project defines one.
- Workflows: actions pinned to a commit, `permissions` minimal, no pull
  request or issue text inside a script or prompt.
- Agent configuration: no widened permissions, no weakened hook, no new MCP
  server or plugin without review.

## 3. Independent review

Dispatch the `security-reviewer` agent with the base and head refs. It has
not seen the implementation discussion; keep it that way and pass only the
refs and the spec path.

## 4. Validate and act

Confirm each finding against the code. Then:

- `critical` and `high`: stop. Report to the human with the exploit scenario
  and the proposed fix. Fix only after they agree on the approach.
- `medium`: fix in this change, with a test that fails without the fix.
- `low`: list in the pull request.

If a real secret is found in the working tree or history, do not just delete
the line: tell the human at once so the credential can be rotated.

## Report

```
Secret scan: PASS | FAIL
Dependencies: n added, n upgraded, concerns: ...
Reviewer verdict: PASS | FAIL
Findings: [severity] file:line - weakness - status (fixed | open)
Needs human decision: ...
```
