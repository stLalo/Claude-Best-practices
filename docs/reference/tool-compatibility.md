# Tool compatibility matrix

Which tool reads which file, and on which surface. This is the evidence
behind the layout of the agent configuration: write once where both tools
read, generate a mirror where they do not.

Checked against vendor documentation (in part through the docs' source
repositories) in December 2026
([sources](sources.md)). Both products change quickly; re-check a cell
before relying on it for something important, and update this page.

Legend: **Y** documented as read. **N** documented as not read, or absent
from the documented list. **?** not documented either way; treat as N.

## Instructions, rules, skills and agents

| File | Claude Code | Copilot in VS Code | Copilot cloud agent | Copilot code review | Copilot CLI |
|------|-------------|--------------------|---------------------|---------------------|-------------|
| `AGENTS.md` | Y, through the import in `CLAUDE.md` (read natively only when no `CLAUDE.md` exists) | Y | Y | Y | Y |
| `CLAUDE.md` | Y | ? | Y | Y | Y |
| `.github/copilot-instructions.md` | N | Y | Y | Y | Y |
| `REVIEW.md` | Y (code review features) | N | N | Y | N |
| `.claude/rules/` | Y | ? | N | N | Y |
| `.github/instructions/` | N | Y | Y | Y | Y |
| `.claude/skills/` | Y | ? | Y | ? | Y |
| `.claude/agents/` | Y | Y | ? | not applicable | Y |
| `.github/agents/` | N | Y | Y | not applicable | Y |

## Hooks, settings and MCP

| File | Claude Code | Copilot in VS Code | Copilot cloud agent | Copilot CLI |
|------|-------------|--------------------|---------------------|-------------|
| `.claude/settings.json` hooks | Y | Y | N | Y |
| `.github/hooks/policy.json` | N | Y | Y | Y |
| `.claude/settings.json` permissions and sandbox | Y | N | N | N |
| `.mcp.json` | Y | Y | N (configured in repository settings) | Y |
| `.github/workflows/copilot-setup-steps.yml` | N | N | Y (sessions that run on GitHub Actions) | N |

## What follows from the matrix

1. **`AGENTS.md` is canonical.** It is the only instruction file every
   surface reads. `CLAUDE.md` imports it; the Copilot file points to it.
   Because Copilot loads both `AGENTS.md` and its own file, repeating content
   in both would spend context twice.
2. **Rules are mirrored.** `.claude/rules/` is the source and
   `.github/instructions/` is generated, because Copilot's cloud agent and
   code review read only the latter. Bodies are byte-identical, so a surface
   that reads both sees the same text.
3. **Agents are mirrored.** The same reasoning, with tool names translated to
   Copilot's aliases.
4. **Skills are not mirrored by default.** `.claude/skills/` is read by
   Claude Code, the Copilot cloud agent and the Copilot CLI. Two cells are
   undocumented. If your team depends on one of them, create the directory
   `.github/skills/` and run `make sync-agent-config`: the generator mirrors
   skills there whenever that directory exists.
5. **Hooks are registered twice and written once.** The cloud agent reads
   only `.github/hooks/`; Claude Code reads only its settings file; VS Code
   and the CLI read both. Both registrations call the same policy scripts,
   and every hook is idempotent, so running twice is harmless.
6. **Permission rules and the sandbox are Claude Code only.** For Copilot,
   the equivalent controls are the hooks, the cloud agent's firewall and
   branch rules.

## Behaviour differences worth knowing

| Topic | Claude Code | GitHub Copilot |
|-------|-------------|----------------|
| Rule globs | A leading `/` anchors at the repository root; a bare `*.md` matches at any depth; brace expansion is supported | Globs are relative to the root; several are joined with commas in one `applyTo` string. The generator translates the first two differences; braces are rejected by validation |
| Hook `ask` verdict | Prompts the user | Prompts on interactive surfaces; the cloud agent treats it as deny |
| Hook failure | A failing guard blocks when `onFailure` is `block` | A non-zero exit from a pre-tool hook denies the call; a timeout allows it |
| Project `allow` rules | Need a trusted workspace; not applied in cloud or headless sessions. Deny and ask rules and hooks always apply | not applicable |
| Custom agent tools | `Read`, `Grep`, `Glob`, `Edit`, `Write`, `Bash` | `read`, `search`, `edit`, `execute` |
| Subagent hooks in front matter | Run | Not carried into the mirror: the write and read-only restrictions on `architect`, `docs-writer` and the reviewers are enforced in Claude Code only. In Copilot the tool list is the limit |
| Where the cloud agent may push | not applicable | Only branches prefixed `copilot/`, as draft pull requests |
| Pull request instructions | The GitHub Action restores `.claude/`, `.mcp.json`, `CLAUDE.md` and `AGENTS.md` from the base branch, so a pull request cannot rewrite its reviewer's instructions | Code review reads instruction files from the pull request's head branch |
| Legacy formats | `.claude/commands/` still works; skills replace it | Prompt files are legacy; this template does not use them |

## Unverified cells

These could not be confirmed from documentation and were not tested against
the live products:

- Whether Copilot in VS Code (default harness) and Copilot code review read
  `.claude/skills/`.
- Whether Copilot in VS Code reads `CLAUDE.md` and `.claude/rules/`.
- The exact argument names Copilot passes to hooks for each file tool. The
  adapter in `.github/hooks/scripts/lib.sh` accepts the common variants.
- Whether surfaces that run Claude-format hooks from `.claude/settings.json`
  set the project-directory variable. The hook commands fall back to the
  working directory when it is unset.
