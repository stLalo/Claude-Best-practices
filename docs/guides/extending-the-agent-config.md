# Extending the agent configuration

How to add or change instructions, rules, skills, subagents, hooks and MCP
servers without creating drift, bloat or a hole in the guardrails. Which file
does what for which tool is in the
[agent configuration map](../reference/agent-config-map.md).

## First decide where it belongs

Each fact has one home. Pick it before writing anything.

| The guidance is... | Home | Test |
|--------------------|------|------|
| Needed in every session, by every agent | `AGENTS.md` | Would an agent get an ordinary task wrong without this line? If not, it does not belong there |
| Specific to Claude Code or to Copilot | `CLAUDE.md` or `.github/copilot-instructions.md` | Does it name a feature only that tool has? |
| A convention for certain kinds of file | A rule in `.claude/rules/` | Can you write the glob for the files it applies to? |
| A procedure with steps | A skill in `.claude/skills/` | Would you otherwise paste the same instructions into several sessions? |
| A role that needs its own context or restricted tools | A subagent in `.claude/agents/` | Does it need a fresh view, or less access than the main session? |
| Something that must happen every time | A hook | Is "followed most of the time" not good enough? |
| A tool, command or file that is off limits or needs approval | A permission rule in `.claude/settings.json`, backed by a hook policy | Can it be expressed as a tool and path pattern? |
| Something that must hold for humans as well | A CI check behind `make verify` | Should a pull request fail when it is violated? |
| Background, rationale, reference | A page under `docs/`, linked from the index | Is it looked up rather than always needed? |
| What reviewers check | `REVIEW.md` | Did a reviewer miss it? |

Prose is followed most of the time, not every time. Every "never" in the
instruction files has a hook, a permission rule or a CI check behind it; keep
it that way.

## Add a rule

1. Create `.claude/rules/<topic>.md` with front matter that holds only
   `paths`, as a YAML list:

   ```markdown
   ---
   paths:
     - "**/*.proto"
     - "api/**/*.yaml"
   ---

   # Interface definitions

   Full standard: `docs/standards/coding-standards.md`.

   - Add fields; never renumber or reuse a field number, because old clients
     still send it.
   ```

2. List patterns separately. Brace expansion is rejected by the validator
   because Copilot does not support it. A leading slash anchors a pattern at
   the repository root.
3. State what to do and why, in a few bullets, and point to the full standard
   under `docs/`. Do not restate what a linter enforces.
4. Run `make sync-agent-config`. It writes the Copilot mirror under
   `.github/instructions/` with the same body. Never edit a mirror: the path
   policy denies it.

## Add a skill

1. Create `.claude/skills/<name>/SKILL.md`. Both tools read this directory.
2. Front matter fields used in this repository:

   | Field | Use |
   |-------|-----|
   | `name` | Lowercase letters, digits and hyphens; must equal the directory name and must not collide with a built-in command or bundled skill (the validator holds the list) |
   | `description` | What the skill does and when to use it, key use first, third person, under 1,024 characters. This is all the agent sees when deciding to load it |
   | `argument-hint` | Shown to the person invoking it |
   | `allowed-tools` | Tools the skill may use without a prompt. Grant the minimum |
   | `disable-model-invocation: true` | For skills with effects outside the repository, such as `open-pr`. Only a human can start them |
   | `context: fork` with `agent` | Run in a separate context and return only the conclusion, as `explore-codebase` does |

3. Write the body as the steps a capable newcomer would follow: commands in
   code blocks, the rules that matter, and the report format. Keep it under
   500 lines; link to `docs/` for background.
4. Add a row to the [agent catalog](../workflow/agent-catalog.md).

## Add a subagent

1. Create `.claude/agents/<name>.md`. Fields used here: `name` (equal to the
   file name), `description` (when the coordinator should delegate to it),
   `tools`, `model`, `effort`, `color` and `hooks`. The body is the system
   prompt: role, method, rules, output format.
2. Grant the fewest tools the role needs. A missing `tools` list is an error,
   because the agent would inherit everything.
3. Restrict what the tools may do where the list alone is too coarse:
   - Read-only reviewers that need a shell register
     `.claude/hooks/readonly-bash.sh` on `Bash` in their front matter. It
     allows repository inspection and nothing that writes.
   - Writers with a narrow remit register `.claude/hooks/restrict-writes.sh`
     on `Edit|Write` with the allowed prefixes as arguments, as `docs-writer`
     and `architect` do.
   - `code-reviewer`, `security-reviewer` and `acceptance-verifier` must not
     have edit tools; the validator enforces it.
4. Run `make sync-agent-config` to write the Copilot mirror under
   `.github/agents/`, and add a row to the agent catalog.

An agent definition grants tools and can register hooks, so
`.claude/agents/` is a governance path: an agent that edits it is asked for
human approval first.

## Add or change a hook

Rules are written once and enforced for both tools.

1. **Policy.** Put the decision in `.claude/hooks/policy/`. A policy script
   takes its subject as arguments or standard input, prints a verdict on the
   first line (`allow`, `ask` or `deny`) and the reason on the following
   lines, and always exits 0. The reason is written for the agent and says
   what to do instead.
2. **Claude Code adapter.** A script in `.claude/hooks/` reads the hook
   payload with `jq`, calls the policy and prints the decision, using the
   helpers in `.claude/hooks/lib/common.sh`. Guard hooks fail closed.
3. **Copilot adapter.** A script in `.github/hooks/scripts/` does the same
   for Copilot's payload, using `.github/hooks/scripts/lib.sh`.
4. **Register** the adapters in `.claude/settings.json` and
   `.github/hooks/policy.json`.
5. **Test.** Add cases to `scripts/agent-config/tests/test_policies.sh`, one
   line per verdict, including the commands that must stay allowed. A gate
   that silently stops matching is worse than no gate.
6. Mark new scripts executable and describe the hook in the
   [hooks reference](../reference/hooks.md).

On some Copilot surfaces both sets of hooks run for the same action, so every
hook must be safe to run twice.

## Add an MCP server

See [MCP servers](mcp-servers.md). Prefer an existing command-line tool when
one does the job.

## Validate

```bash
make sync-agent-config     # regenerate the mirrors
make agent-config-check    # validate, fail on drift, run the policy tests
make docs-check            # links and paths in docs
```

`make agent-config-check` runs three things in order: the validator, the
drift check (`scripts/agent-config/sync.py` with `--check`) and the policy
regression tests in `scripts/agent-config/tests/test_policies.sh`.

`scripts/agent-config/validate.py` checks that JSON parses, hook commands
point at executable scripts, rules have `paths`, skill and agent front matter
is sound, instruction files stay within their line budgets (150 lines for
`AGENTS.md`, 60 for `CLAUDE.md`, 80 for `.github/copilot-instructions.md`),
`.mcp.json` holds no literal credentials, and workflows declare permissions
and keep untrusted event text out of scripts and prompts.

## Governance

Settings, hooks, subagent definitions, workflows, code owners, `.mcp.json`,
`scripts/agent-config/`, `scripts/dev/` and the `Makefile` are the guardrails
themselves, or code the guardrails run. An agent editing them is asked for
human approval by the path policy (the Copilot cloud agent is refused
outright), and `.github/CODEOWNERS` routes the pull request to their owners.
Explain what changes and why; never weaken a gate to get past it. Rules and
skills are not gated by the hooks, but they are covered by code-owner
review.
