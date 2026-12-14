# Certification mapping

How this repository's setup maps to the Claude Certified Architect exam
guides. Use it two ways: to check that the setup covers what the guides teach,
and as a worked example when studying for the exams. Provenance of every
claim is in [sources](sources.md).

## The credentials

| Code | Credential | Guide used here |
|------|------------|-----------------|
| CCAR-F | Claude Certified Architect - Foundations | Version 1.0, July 2026, read in full. Five domains, 30 task statements |
| CCAR-P | Claude Certified Architect - Professional | Version 1.0, July 2026, read in full. Seven domains, 38 objectives |
| CCAR-P | Professional, revised | Version 1.1, effective 7 December 2026. Seen only through secondary sources: the host of the official PDF was not reachable when this was written |

The December 2026 revision of the Professional guide keeps the seven domains,
changes the weights (18 / 13 / 21 / 17 / 16 / 7 / 8 per cent), moves to 70
items of which 60 are scored, and restates the blueprint as 39 named skills.
Read the current official guide before relying on the detail below.

## Foundations (CCAR-F)

| Domain | Weight | What the guide teaches | Where this repository does it |
|--------|--------|------------------------|-------------------------------|
| 1. Agentic architecture and orchestration | 27% | Coordinator and subagent patterns; explicit context passing; hooks for rules that must always hold; decomposition; session state, resume and fork | [Orchestration](../workflow/orchestration.md), `.claude/skills/orchestrate/SKILL.md`, `.claude/agents/`, [hooks](hooks.md), [ADR 0004](../adr/0004-deterministic-gates-in-hooks.md) |
| 2. Tool design and MCP integration | 18% | Clear tool descriptions; structured errors; least-privilege tool sets per agent; project-level MCP configuration with environment expansion | Tool lists in `.claude/agents/`, `.mcp.json`, [MCP servers](../guides/mcp-servers.md), structured result formats in every subagent |
| 3. Claude Code configuration and workflows | 20% | Instruction-file hierarchy and imports; path-scoped rules; skills with forked context and tool grants; plan mode; iterative refinement; CI integration | `CLAUDE.md`, `AGENTS.md`, `.claude/rules/`, `.claude/skills/`, `.claude/settings.json`, [CI and automation](../guides/ci-and-automation.md) |
| 4. Prompt engineering and structured output | 20% | Explicit criteria over vague instructions; examples of severity; structured output; validation and retry; independent review passes | `REVIEW.md`, the reviewer agents' severity definitions and output formats, [review policy](../workflow/review-policy.md) |
| 5. Context management and reliability | 15% | Preserving critical facts across long sessions; escalation and human handoff; error propagation; scratchpad files; provenance | [Context management](../workflow/context-management.md), [escalation and handoff](../workflow/escalation-and-handoff.md), `.claude/hooks/pre-compact.sh`, `.claude/skills/handoff/SKILL.md` |

### Practices from the Foundations guide, and their implementation

| Practice | Implementation |
|----------|----------------|
| Use hooks, not prompt text, for rules that must hold every time | Command, path, secret and comment policies; the stop gate |
| Keep shared instructions at project level, in version control | `AGENTS.md` and `CLAUDE.md` at the root, reviewed through `.github/CODEOWNERS` |
| Scope conventions with path rules instead of one large instruction file | Nine rules under `.claude/rules/`, each with `paths` |
| Run verbose or exploratory work in a forked context | `.claude/skills/explore-codebase/SKILL.md` uses a forked context with the Explore agent |
| Restrict the tools a skill or agent may use | `allowed-tools` on skills; `tools` on every subagent; read-only reviewers |
| Plan before multi-file or architectural changes; act directly on small ones | `/plan-change` and [risk tiers](../workflow/risk-tiers.md) |
| Iterate test-first with concrete failing cases | `.claude/rules/testing.md`, the `implementer` agent's build loop |
| Interview the requester when requirements are open | Step 1 of `.claude/skills/plan-change/SKILL.md` |
| Review with an independent instance, not the author's session | `code-reviewer`, `security-reviewer`, `acceptance-verifier`; the review workflows |
| Review per file, then across files | Method in `.claude/agents/code-reviewer.md` and `/review-change` |
| Give reviewers explicit criteria and severity examples | `REVIEW.md` |
| Pass context to subagents explicitly; they inherit none | The brief template in `/orchestrate` |
| Return structured errors, never a silent empty result | Status fields (`DONE`, `NEEDS_CONTEXT`, `BLOCKED`) in every subagent |
| Persist state to files for long tasks | Plan progress logs, `.claude/scratch/`, the manifest in `/orchestrate` |
| Involve a human for irreversible or high-stakes actions only | `ask` verdicts, tier gates, "agents never merge" |
| Treat retrieved and tool content as untrusted | Stated in `AGENTS.md`, the reviewer agents and [agent security](../security/agent-security.md) |
| Run headless in CI with caps and explicit tools | `.github/workflows/` |

## Professional (CCAR-P)

Weights are from version 1.0, with the December 2026 revision in brackets.

| Domain | Weight | Where this repository is the worked example |
|--------|--------|---------------------------------------------|
| 1. Solution design and architecture | 17% (18%) | [ADLC](../workflow/adlc.md), [orchestration](../workflow/orchestration.md), [architecture overview](../architecture/overview.md), [ADRs](../adr/README.md) |
| 2. Models, prompting and context engineering | 13% (13%) | Progressive disclosure from `AGENTS.md` to rules, skills and docs; model and effort tiers per subagent; [context management](../workflow/context-management.md) |
| 3. Integration | 19% (21%) | Least privilege per agent (the guide's own sample answer: remove a capability, do not merely monitor it); `.mcp.json`; progressive discovery over monolithic context; the command contract |
| 4. Evaluation, testing and optimization | 16% (17%) | [Learning loop](../workflow/learning-loop.md) with an eval set drawn from real failures; policy regression tests; the hook decision log; the definition-of-done gate |
| 5. Governance, safety and risk management | 14% (16%) | [Agent security](../security/agent-security.md), [threat model](../security/threat-model.md), [risk tiers](../workflow/risk-tiers.md), human gates, code owners |
| 6. Stakeholder communication and lifecycle management | 14% (7%) | Specs with acceptance criteria, plans with decision logs, ADRs, the pull request template, [handoff](../workflow/escalation-and-handoff.md) |
| 7. Developer productivity and operational enablement | 7% (8%) | The whole of `.claude/` and `.github/`; [adoption guide](../guides/adopting-this-template.md); runbooks |

The December 2026 revision names three skills in domain 7. This repository
covers them as follows:

| Named skill | Coverage |
|-------------|----------|
| Packaging and distributing Claude Code workflows | Skills and agents are committed and shared through the repository. Packaging them as a plugin, a marketplace and managed settings for many repositories is described as the next step in the [adoption guide](../guides/adopting-this-template.md), not built here |
| Agent SDK and Claude Code configuration | Permission modes, hooks, subagent definitions and headless runs in CI are all present and documented |
| Accountability for AI-generated code | The author never reviews its own work; evidence in every pull request; code owners; a human merges; commit trailers carry attribution |

## What the guides cover that a repository cannot

Model selection economics, prompt caching, retrieval pipeline design,
regulatory compliance, and stakeholder discovery are exam content with no
natural home in a repository template. They are out of scope here.
