# 0002. AGENTS.md is the canonical instruction file

- Status: accepted
- Date: 2026-12-14
- Deciders: repository maintainers

## Context and problem statement

This repository is worked on by Claude Code and GitHub Copilot. Each has its
own instruction file (`CLAUDE.md`, `.github/copilot-instructions.md`), and
both also read `AGENTS.md`. Claude Code reads `AGENTS.md` on its own only when
no `CLAUDE.md` exists. Several Copilot surfaces load `AGENTS.md`,
`copilot-instructions.md` and a root `CLAUDE.md` together. Where should the
shared instructions live so that every tool gets the same guidance once?

## Decision drivers

- Both tools must receive identical core instructions.
- Duplicated text drifts, and agents act on whichever copy they read.
- Instructions loaded twice waste context in every session.
- Tool-specific notes still need a home.

## Considered options

1. Duplicate the full instructions in each tool's file.
2. Make `CLAUDE.md` canonical and point the others at it.
3. Make `AGENTS.md` canonical; keep the tool files thin.

## Decision outcome

Chosen option: **`AGENTS.md` is canonical**, because it is the one file every
tool reads, and thin tool files avoid both drift and double loading.

- [AGENTS.md](../../AGENTS.md) holds everything every agent needs in every
  session, in about 100 lines.
- [CLAUDE.md](../../CLAUDE.md) begins with `@AGENTS.md`, which imports it, and
  adds only notes that apply to Claude Code.
- `.github/copilot-instructions.md` is a short pointer to `AGENTS.md` plus
  notes that apply only to GitHub Copilot. It repeats nothing.

### Consequences

- Good: one place to edit; both tools change together.
- Good: other agents that follow the `AGENTS.md` convention work without
  extra files.
- Good: `AGENTS.md` stays small because tool specifics live elsewhere.
- Bad: authors must decide whether a note is shared or tool-specific.
- Bad: the import in `CLAUDE.md` is a Claude Code feature; if it stopped
  working, Claude Code would lose the shared instructions silently.

### Confirmation

`make agent-config-check` (`scripts/agent-config/validate.py`) checks that
`CLAUDE.md` imports `AGENTS.md` and that the instruction files stay within
their size limits. `code-reviewer` flags content duplicated between the three
files.

## Pros and cons of the options

### Duplicate the instructions in each file

- Good, because each tool's file is self-contained.
- Bad, because the copies drift within weeks.
- Bad, because Copilot surfaces that load all three files receive the same
  text three times.

### CLAUDE.md canonical

- Good, because Claude Code reads it natively with no import.
- Bad, because not every Copilot surface reads `CLAUDE.md`, and other agents
  do not.
- Bad, because it ties shared guidance to one vendor's file name.

### AGENTS.md canonical

- Good, because every tool in use reads it.
- Good, because tool files shrink to a few lines each.
- Bad, because it depends on the import described above.

## More information

- Which file is read by which tool and surface:
  [tool-compatibility.md](../reference/tool-compatibility.md) and
  [agent-config-map.md](../reference/agent-config-map.md).
- Path-scoped guidance does not belong in any of these files; see
  [ADR 0005](0005-single-source-for-rules-and-agents.md).
- Revisit if a tool in use stops reading `AGENTS.md`, or if Claude Code reads
  it alongside `CLAUDE.md` without an import.
