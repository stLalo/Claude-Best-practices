# Runbook: agent incident

Use this when an AI agent did something it should not have. The order is
always the same: **contain, preserve evidence, recover, then fix the harness
so it cannot recur.** Containment and anything irreversible are a human's
steps; an agent that notices an incident stops what it is doing and reports
it plainly, including when it caused it.

## Severity and who to notify

| Severity | Examples | Notify |
|----------|----------|--------|
| High | A real credential left the machine (pushed, posted in a comment, sent to a third party); production data or a protected branch was changed or deleted; a guardrail was disabled on the default branch | <!-- ADOPT: security contact and on-call, within minutes --> |
| Medium | A secret was written to a local file or commit that was not pushed; an unwanted push or pull request on a feature branch; an agent acted on instructions found in an issue, a web page or tool output; a runaway job spent real money | <!-- ADOPT: repository owners, the same day --> |
| Low | A destructive command hit only local, recoverable work; a hook was bypassed locally with no further effect | <!-- ADOPT: the team channel; record it for the next configuration audit --> |

When in doubt, treat it as the higher severity. Vulnerabilities in the
project itself are reported as described in [SECURITY.md](../../SECURITY.md).

## Contain

Stop the session first (interrupt the agent, close the terminal, or cancel
the workflow run). Then, by case:

| Case | Immediate steps |
|------|-----------------|
| A secret was exposed or committed | **Rotate or revoke the credential first.** Deleting the line does not un-leak it, and history, forks, caches and logs may hold copies. Only then remove it from the working tree and, if it was pushed, clean the history with the repository owner (this rewrites published history: a human decision). Check the provider's audit log for use of the credential |
| A destructive command ran | Stop writing to the affected location. Recover from `git reflog`, the stash, editor history or backups before doing anything else there |
| An unwanted push, branch or pull request | Close the pull request. Revert with a new commit (`git revert`) rather than rewriting history. Delete the branch only after the evidence is saved |
| A runaway loop or unexpected cost | Cancel the run in the Actions tab, or `gh run cancel` with the run id. Disable the workflow with `gh workflow disable` and its file name until the cause is known. Check the spend at the model provider and set or lower its limit |
| The agent followed injected instructions | Treat everything the session did after reading the hostile text as suspect: review its commands, edits, comments and outbound requests. Revoke any token the session could reach. Remove or quarantine the hostile content (issue text, file, page) so the next session does not read it |
| A guardrail was weakened (hook, setting, workflow, code owners, MCP server) | Restore the file from the default branch. Review every change made while the guardrail was down. If the change reached the default branch, check how it passed code-owner review |

Revoke the session's access when the cause is unclear: the token in
`GITHUB_MCP_TOKEN`, the model provider key used by the workflows, and any
cloud credentials on the machine.

## Preserve evidence

Collect before cleaning up; several of these live only on the machine where
the session ran and are not committed.

| Evidence | Where |
|----------|-------|
| The session transcript | The agent tool's session history on that machine, or the workflow run log |
| Hook decisions (what was denied, asked, bypassed) | `.claude/scratch/hook-decisions.jsonl` |
| Changes to settings and skills during the session | `.claude/scratch/config-audit.jsonl` |
| Stop gate output | `.claude/scratch/gate/` |
| What changed in the repository | `git reflog`, `git log --all`, `git status`, `git diff` |
| Workflow activity | `gh run list` and `gh run view` with `--log`, plus the repository's audit log |
| What the agent read just before | The issue, comment, page or tool result it was given |

Copy what you need out of the scratch directory; it is ignored by git and a
cloud session's machine does not persist.

## Recover

1. Confirm containment: the credential is dead, the workflow is disabled or
   fixed, the branch is in a known state.
2. Restore the repository: revert commits, restore files from the default
   branch, re-run `make verify` and `make agent-config-check`.
3. Re-run `make security-scan` on the branch and check the pull request
   history for the same secret or change elsewhere.
4. Re-enable what was disabled, one piece at a time, once the cause is fixed.
5. Tell the people who were notified that it is resolved, and what remains.

## Follow up

Within a few days, write a short blameless account. An agent's mistake is a
defect in the harness or in the task it was given, and the account treats it
that way.

```markdown
# Incident: <one line>  (<date>, severity)

## What happened
Timeline of facts, with the evidence for each.

## Impact
What was exposed, changed, lost or spent.

## Why it was possible
Which layer should have stopped it and did not: instructions, a rule, a
skill, tool access, a hook policy, permissions, the sandbox, review, CI.

## What we changed
The fix in the harness, with the pull request and the test that proves it.

## What we are still exposed to
```

Then fix the right layer, following the
[learning loop](../workflow/learning-loop.md):

| The gap was | Fix |
|-------------|-----|
| A command or file access that should never be allowed | A pattern in the policy scripts under `.claude/hooks/policy/`, with a case in `scripts/agent-config/tests/test_policies.sh` |
| An agent with more access than its role needs | Its tool list, a permission rule in `.claude/settings.json`, or a narrower token |
| Untrusted text treated as instructions | The skill or workflow that fed it in; pass identifiers, not content ([agent security](../security/agent-security.md)) |
| A procedure done wrongly | The skill that describes it |
| A reviewer that missed it | `REVIEW.md` or the reviewer agent's checklist |
| Missing knowledge | A page under `docs/`, linked from the index |

Hooks are guardrails against mistakes, not a security boundary. If the
incident shows that a hook was the only thing between an agent and serious
harm, add a real boundary: the sandbox, a narrower credential, branch
protection or a required review. Record the incident in the
[threat model](../security/threat-model.md) if it revealed a threat that was
not listed.

<!-- ADOPT: where incident write-ups are stored, and any reporting duties
(customers, regulators) that apply to your organisation. -->
