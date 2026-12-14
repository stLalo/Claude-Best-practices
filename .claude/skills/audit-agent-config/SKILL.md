---
name: audit-agent-config
description: Audits the repository's agent configuration - instruction files, rules, skills, subagents, hooks, settings, MCP servers and the generated Copilot mirrors - for errors, drift, bloat, conflicts and security problems, and turns recent agent mistakes into configuration fixes. Use after changing anything under .claude/ or .github/, after an agent got something wrong that better configuration would have prevented, or on a schedule.
argument-hint: "[what went wrong, or an area to focus on]"
---

# Audit the agent configuration

The configuration is a product: it has defects, it drifts and it grows
stale. Map of the parts: `docs/reference/agent-config-map.md`. How to change
them: `docs/guides/extending-the-agent-config.md`. The reasoning behind this
routine: `docs/workflow/learning-loop.md`.

Trigger: $ARGUMENTS

## 1. Mechanical validation

```bash
make agent-config-check
```

This validates JSON and front matter, checks that hook scripts exist and are
executable, flags skills whose names collide with built-in commands, checks
size limits on instruction files, and fails if the generated Copilot files
differ from their sources. Fix everything it reports; regenerate with
`make sync-agent-config`.

## 2. Learn from failures

For each recent agent mistake (a failed review, a CI failure, a human
correction, or the trigger above), find the cause and the right home for the
fix:

| Cause | Fix belongs in |
|-------|----------------|
| The agent lacked a fact | `docs/`, with a pointer from `AGENTS.md` or a rule |
| A convention for certain files was unknown | a rule in `.claude/rules/` with `paths` |
| A procedure was done wrong or inconsistently | a skill |
| A must-always rule was broken despite being written down | a hook, a permission rule or a CI check |
| The agent had a tool it should not have, or lacked one it needed | the agent's tool list or the permission rules |
| A reviewer missed it | `REVIEW.md` or the reviewer agent's checklist |

Review `.claude/scratch/hook-decisions.jsonl` if present: rules that fire
often point at missing guidance; rules that produce false positives need
tightening.

## 3. Quality review

- `AGENTS.md`: near 100 lines; every line would cause a mistake if removed;
  nothing duplicated from `docs/`; every command and path is real.
- Rules: each has `paths`; none restates a linter; no two conflict.
- Skills: descriptions say what and when, key use first; no overlap that
  makes selection ambiguous; side-effect skills are user-invoked only.
- Subagents: least privilege; reviewers are read-only; descriptions say when
  to delegate; output formats are explicit.
- Hooks: each blocks with a message that says what to do instead; none can
  loop; each is still justified by a failure it prevents.
- Settings and MCP: no secrets; deny rules still cover secret files; every
  MCP server is needed and comes from a trusted source.
- Every "never" in prose has a hook, a permission rule or a CI check behind
  it.

## 4. Prune

Remove configuration that no longer earns its place: a rule the linter now
enforces, a skill nobody runs, an instruction newer models follow without
being told. Less text followed well beats more text followed partly.

## Rules

Changes to settings, hooks, workflows and MCP servers are governance changes:
the edit hook asks for human approval and CODEOWNERS review applies. Propose
them clearly; do not work around the prompt.

## Report

```
agent-config-check: PASS | FAIL
Fixed: file - problem - change
Proposed (needs human approval): file - problem - proposed change
Lessons encoded: failure -> where the fix now lives
Removed: file or line - why it no longer earns its place
```
