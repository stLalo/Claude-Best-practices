# Threat model

A template for the adopting repository's threat model, plus a section that is
already filled in: the threats that AI agents add to any repository and the
mitigations this template provides for them.

Update this page when a trust boundary, entry point or sensitive asset
changes. Such a change is tier 2
([risk-tiers.md](../workflow/risk-tiers.md)).

## System summary

<!-- ADOPT: two or three sentences on what the system does, who uses it and where it runs. Link to docs/architecture/overview.md. -->

See [architecture/overview.md](../architecture/overview.md).

## Assets

What an attacker wants, and what its loss would cost.

| Asset | Why it matters | Where it lives |
| --- | --- | --- |
| <!-- ADOPT: e.g. customer records --> | <!-- ADOPT: confidentiality, integrity or availability impact --> | <!-- ADOPT: store, service --> |
| Credentials and signing keys | Grant access to everything else | Secret manager; never the repository |
| Source code and CI configuration | Integrity of what is shipped | This repository |

## Actors

| Actor | Trust | Capabilities |
| --- | --- | --- |
| <!-- ADOPT: anonymous user --> | Untrusted | <!-- ADOPT --> |
| <!-- ADOPT: authenticated user --> | Limited | <!-- ADOPT --> |
| <!-- ADOPT: operator or administrator --> | High | <!-- ADOPT --> |
| External contributor | Untrusted | Opens issues and pull requests, writes comments |
| AI agent (local or cloud session, CI job) | Limited: trusted to attempt the task, not to hold authority | Reads and edits the working tree, runs commands inside the sandbox, opens pull requests |
| Maintainer | High | Approves and merges, changes governance files |

## Trust boundaries

<!-- ADOPT: list each boundary where data moves between trust levels, e.g. internet to API, API to database, service to third-party API. -->

Boundaries every agent-enabled repository has:

- repository content written by outsiders (issues, pull requests, comments)
  entering an agent's context
- web pages, tool results and MCP server responses entering an agent's context
- the agent's sandbox to the developer's machine and credentials
- the pull request to the protected branch
- the CI job to its token and secrets

## Entry points

| Entry point | Data accepted | Validation |
| --- | --- | --- |
| <!-- ADOPT: e.g. POST /orders --> | <!-- ADOPT --> | <!-- ADOPT --> |

## Threats by STRIDE

<!-- ADOPT: fill in one row per credible threat. Delete categories that do not apply only after stating why. -->

| Category | Threat | Affected asset | Mitigation | Status |
| --- | --- | --- | --- | --- |
| Spoofing | <!-- ADOPT --> | | | |
| Tampering | <!-- ADOPT --> | | | |
| Repudiation | <!-- ADOPT --> | | | |
| Information disclosure | <!-- ADOPT --> | | | |
| Denial of service | <!-- ADOPT --> | | | |
| Elevation of privilege | <!-- ADOPT --> | | | |

Practices that mitigate the common cases are in
[secure-coding.md](secure-coding.md).

## Threats introduced by AI agents

These apply to this repository as shipped. Each mitigation exists in the
template; the last column says what the adopter must still configure.

| Threat | How it happens | Mitigation in this template | You must also |
| --- | --- | --- | --- |
| Prompt injection | Instructions hidden in an issue, pull request, comment, web page, tool result, MCP response or third-party skill redirect the agent | Instruction files state that such content is data; CI workflows pass event text as data, never inside prompts or scripts; agent jobs list who may trigger them; reviewers and humans gate the merge | Keep human approval required on the protected branch |
| Secret exfiltration | The agent reads a credential and writes it to a file, a log, a commit or a network destination | Path policy and permission rules deny reading `.env` files, key material and secrets directories; the command policy denies reading them through the shell and asks before environment dumps; new text and prompts are scanned for credential patterns; the sandbox denies reading credential directories in the home directory and restricts network destinations | Give agents and CI the narrowest credentials that work; enable secret scanning and push protection on the host |
| Destructive commands | A mistaken or injected command deletes work or changes remote systems | The command policy denies recursive deletion of the root, home or working tree, force pushes and pushes to protected branches; it asks before history rewrites, `sudo`, publishing, deploying and destructive SQL | Run agents in a sandbox or container, not with production credentials |
| Malicious configuration change | A change to `.claude/`, `.github/` or `.mcp.json` weakens a guardrail or adds a hostile hook, workflow or server | Edits to governance files return `ask`; `.github/CODEOWNERS` requires owner review; configuration changes in a session are appended to an audit log; pull request automation reads agent configuration from the base branch | Enforce code-owner review in branch protection |
| Supply chain through agent-added dependencies | The agent adds a package that is malicious, imitates a real one or does not exist | Dependency changes are tier 2 and need justification and review; lockfiles cannot be hand-edited; piping downloads into a shell is denied; third-party skills, plugins and MCP servers are pinned and reviewed | Enable dependency review and automated updates |
| Over-broad CI tokens | An agent job with write permissions is steered into pushing code, changing workflows or leaking secrets | Workflows default to `permissions: contents: read` and raise per job; actions are pinned to commit SHAs; agent jobs have turn or budget caps and explicit tool lists; no `pull_request_target` with pull request code | Store only the secrets each workflow needs; review who can trigger workflows |
| Unbounded consumption | A looping agent burns budget or blocks CI | The stop gate gives up after three failed attempts; workflows set `timeout-minutes` and concurrency groups | Set spending limits with your provider |
| Over-trust in agent output | A human approves a plausible but wrong change | Independent review with validated findings; the definition of done requires evidence and a list of what was not verified | Keep reviews small enough to read |

The layers behind these mitigations, and their limits, are described in
[agent-security.md](agent-security.md). Hooks are guardrails against mistakes;
the sandbox, the credentials an agent holds and the protected branch are the
security boundaries.

## Assumptions and open risks

<!-- ADOPT: list what this model assumes (e.g. the cloud provider's isolation holds) and the risks accepted, with an owner and a review date for each. -->

## Review

<!-- ADOPT: who reviews this page and how often. -->

Re-read this page when starting a tier 2 change and update it in the same pull
request if the change alters an asset, actor, boundary or entry point.
