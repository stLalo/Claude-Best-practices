# Sources

The research this setup is built on, gathered in December 2026. Each entry
says how far it was verified, so you know what to re-check.

- **Read directly**: the primary document was fetched and read.
- **Source repository**: the page's source was read in the public repository
  the site is built from, because the site itself was not reachable.
- **Indirect**: known through a mirror, search excerpts, or prior knowledge
  that was not re-checked. Treat specifics as unverified.
- **Community**: a third-party view; useful, not authoritative.

The research ran in a network-restricted environment that could reach
`anthropic.com`, `claude.com`, `code.claude.com` and `github.com`, and little
else. That is why several primaries are marked indirect.

Agent tooling changes monthly. Treat this page as a snapshot: when a fact
matters, open the source, and update the affected page in the same change.

## Certification guides

| Source | Verification |
|--------|--------------|
| Claude Certified Architect - Foundations exam guide, version 1.0, July 2026 (official PDF) | Read directly |
| Claude Certified Architect - Professional exam guide, version 1.0, July 2026 (official PDF) | Read directly |
| Claude Certified Architect - Professional exam guide, revision effective 7 December 2026 | Indirect: the hosting domain was not reachable |
| <https://claude.com/resources/articles/four-role-based-claude-certifications> | Read directly |
| <https://www.anthropic.com/news/claude-partner-network> | Read directly |
| <https://anthropic-partners.skilljar.com/page/faq-certifications> | Not reachable; listed for follow-up |
| <https://www.pearsonvue.com/us/en/anthropic.html> | Not reachable; listed for follow-up |
| Community study guides and write-ups of the December 2026 changes | Community |

Mapping to this repository: [certification mapping](certification-mapping.md).

## Claude Code

All read directly from <https://code.claude.com/docs/en/> at CLI version
2.1.346.

| Topic | Page |
|-------|------|
| Instruction files, imports, path rules | <https://code.claude.com/docs/en/memory> |
| Settings, permissions | <https://code.claude.com/docs/en/settings>, <https://code.claude.com/docs/en/permissions>, <https://code.claude.com/docs/en/permission-modes> |
| Hooks | <https://code.claude.com/docs/en/hooks>, <https://code.claude.com/docs/en/hooks-guide> |
| Skills | <https://code.claude.com/docs/en/skills>, <https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices> |
| Subagents | <https://code.claude.com/docs/en/sub-agents> |
| MCP | <https://code.claude.com/docs/en/mcp> |
| Sandbox | <https://code.claude.com/docs/en/sandboxing>, <https://code.claude.com/docs/en/sandbox-reference> |
| CI and headless use | <https://code.claude.com/docs/en/github-actions>, <https://code.claude.com/docs/en/headless> |
| Actions | <https://github.com/anthropics/claude-code-action>, <https://github.com/anthropics/claude-code-security-review> |
| Plugins used in review | <https://github.com/anthropics/claude-plugins-official> |

## GitHub Copilot

Verification: source repository. The published sites were not reachable, so
these pages were read in the repositories they are built from
(<https://github.com/github/docs> and
<https://github.com/microsoft/vscode-docs>) at their head on 14 December
2026. The links below are the published equivalents.

| Topic | Page |
|-------|------|
| Which surface reads which instruction file | <https://docs.github.com/en/copilot/reference/custom-instructions-support> |
| Customization overview | <https://docs.github.com/en/copilot/reference/customization-cheat-sheet> |
| Repository instructions | <https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/add-custom-instructions/add-repository-instructions> |
| Custom agents | <https://docs.github.com/en/copilot/reference/custom-agents-configuration> |
| Hooks | <https://docs.github.com/en/copilot/reference/hooks-reference>, <https://code.visualstudio.com/docs/agent-customization/hooks> |
| Skills | <https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/add-skills> |
| Cloud agent environment | <https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/customize-the-agent-environment> |
| Cloud agent MCP | <https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/configure-mcp-servers> |
| Code review | <https://docs.github.com/en/copilot/tutorials/customize-code-review> |
| Using Claude-format files in VS Code | <https://code.visualstudio.com/docs/agent-customization/migrate-customizations> |
| Code owners and rulesets | <https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners>, <https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets> |

What could not be confirmed is listed under "Unverified cells" in the
[tool compatibility matrix](tool-compatibility.md).

## Agent-ready repositories and the agentic development life cycle

| Source | Used for | Verification |
|--------|----------|--------------|
| <https://www.anthropic.com/engineering/building-effective-agents> | Workflow and agent patterns | Read directly |
| <https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents> | Progressive disclosure, compaction | Read directly |
| <https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents> | Progress files, clean handoffs | Read directly |
| <https://www.anthropic.com/engineering/multi-agent-research-system> | Coordinator briefs, parallelism | Read directly |
| <https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills> | Skill design | Read directly |
| <https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents> | Eval sets from real failures | Read directly |
| <https://www.anthropic.com/engineering/claude-code-sandboxing> | Sandbox as the boundary | Read directly |
| <https://openai.com/index/harness-engineering/> | Short map file, docs as system of record, doc gardening | Indirect (read through a mirror) |
| <https://github.com/agentsmd/agents.md> | The `AGENTS.md` convention | Read directly |
| <https://github.com/adr/madr> | ADR format | Read directly |
| <https://github.com/github/spec-kit> | Spec, plan, tasks flow | Read directly |
| <https://github.com/obra/superpowers> | Test-first, review and debugging disciplines | Read directly |
| <https://github.com/trailofbits/claude-code-config> | Hardened settings and hooks | Read directly |
| <https://github.com/gsaini/adlc-getting-started> | Life-cycle phases | Community, read directly |
| <https://www.epam.com/insights/ai/blogs/agentic-development-lifecycle-explained> | Life-cycle phases | Community, indirect |
| <https://www.endorlabs.com/learn/the-secure-agentic-development-lifecycle-adlc-explained> | Security in each phase | Community, indirect |
| <https://martinfowler.com/articles/exploring-gen-ai/context-engineering-coding-agents.html> | Context layers | Indirect |
| <https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/> | Private data, untrusted content and exfiltration | Indirect |
| <https://www.aikido.dev/blog/promptpwnd-github-actions-ai-agents> | Prompt injection through workflow inputs | Indirect |
| <https://research.checkpoint.com/2026/rce-and-api-token-exfiltration-through-claude-code-project-files-cve-2025-59536/> | Project configuration as an attack surface | Indirect |

## What this page is not

It is not a claim that every statement in `docs/` was tested against the live
products. The hooks, the generator, the validator and the docs checker were
run and tested in this repository. Behaviour of hosted services (review
workflows, the Copilot cloud agent, managed code review) was taken from the
documentation above and not exercised end to end.
