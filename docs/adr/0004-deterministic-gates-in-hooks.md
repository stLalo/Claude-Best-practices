# 0004. Deterministic gates in hooks

- Status: accepted
- Date: 2026-12-14
- Deciders: repository maintainers

## Context and problem statement

Instruction files are followed most of the time. For some rules that is not
enough: one read of a secrets file, one force push or one "done" with failing
tests causes real damage or a failed review. Agents also run in modes where
permission prompts are reduced or absent. Which rules get mechanical
enforcement, where does that enforcement live, and how strict is it?

## Decision drivers

- Rules that must hold every time cannot depend on the model's compliance.
- Claude Code and GitHub Copilot must be held to the same policy.
- Blocking must be rare enough that people do not disable it.
- Read-only sessions must never be blocked.
- An agent must never loop forever against a gate it cannot satisfy.

## Considered options

1. Prose only: state the rules in `AGENTS.md` and rely on review.
2. Permission rules only, in `.claude/settings.json`.
3. CI only: let the pull request checks catch violations.
4. Hooks backed by shared policy scripts, with permission rules and CI as
   further layers (strict gates).

## Decision outcome

Chosen option: **hooks backed by shared policy scripts, plus permission rules
and CI**, because only hooks act at the moment of the action, for both tools,
with a message telling the agent what to do instead.

Structure:

- Policy lives in tool-neutral scripts in `.claude/hooks/policy/`. Each prints
  a verdict and a reason.
- Claude Code adapters in `.claude/hooks/*.sh` and GitHub Copilot adapters in
  `.github/hooks/scripts/*.sh` translate each tool's hook input and output and
  call the same policy scripts.

Strict gates:

| Gate | Behaviour |
| --- | --- |
| Secrets and protected files | Reading or writing secret files is denied; writing `.git/`, dependencies, build output, lockfiles and generated files is denied; text containing a credential pattern is not written |
| Destructive commands | Recursive deletion of the root, home or working tree, force pushes, pushes to protected branches, `--no-verify` and downloads piped into a shell are denied |
| Governance files | Edits to settings, hooks, workflows, CODEOWNERS, MCP configuration and `scripts/agent-config/` ask a human |
| Irreversible or outward-facing commands | History rewrites, `sudo`, publish, deploy, merge and destructive SQL ask a human |
| Edit quality | After each edit the file is formatted and linted; lint errors and placeholder comments block |
| Stop | The agent cannot finish while `make verify-fast` fails |

The stop gate records a fingerprint of the working tree at session start and
after each passing run. It runs the checks only when the tree differs, so
sessions that only read are never blocked. After three consecutive blocked
attempts it lets the agent stop and shows the failure to the human.

### Consequences

- Good: the costliest mistakes are stopped before they happen, in any
  permission mode.
- Good: one policy for both tools; a fix to a pattern applies everywhere.
- Good: every block explains the alternative, so the agent can continue.
- Bad: friction. Legitimate actions sometimes prompt a human.
- Bad: false positives. Patterns match text, so an unusual but safe command
  can be blocked, and the scripts need maintenance.
- Bad: hooks are **not a security boundary**. A command can be rewritten to
  avoid a pattern. The sandbox, the credentials an agent holds and the
  protected branch are the boundaries
  ([agent-security.md](../security/agent-security.md)).
- Bad: hooks require `bash` and `jq`; guard hooks block tool calls when `jq`
  is missing.
- Bad: tools that read both hook configurations may run a policy twice, so
  every policy script must be safe to repeat.

### Confirmation

- `make agent-config-check` verifies that every hook referenced in
  `.claude/settings.json` exists and is executable.
- `ci.yml` runs `make verify`, repeating the checks server-side where a local
  hook cannot be bypassed.
- Changes to the policy scripts are tier 2 and need code-owner review.

## Pros and cons of the options

### Prose only

- Good, because it costs nothing to run.
- Bad, because compliance is probabilistic, and worst for prohibitions.

### Permission rules only

- Good, because they are built in and declarative.
- Bad, because shell patterns are coarse, they give no tailored guidance, and
  they do not cover GitHub Copilot.

### CI only

- Good, because it cannot be bypassed locally.
- Bad, because it acts after the damage: the secret is already read, the
  branch already pushed.

### Hooks with shared policy, permission rules and CI

- Good, because each layer covers what the others miss.
- Bad, because of the friction and maintenance listed above.

## More information

- Hook reference: [hooks.md](../reference/hooks.md).
- What to do when blocked: [hook-blocked.md](../runbooks/hook-blocked.md).
- Principle: [golden principle 2](../golden-principles.md).
- Deliberately not gated: completion of individual tasks in agent teams,
  because blocking while a test is still red would break the test-first loop.
- Revisit a pattern when it produces repeated false positives
  ([learning-loop.md](../workflow/learning-loop.md)).
