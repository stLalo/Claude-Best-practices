# Learning loop

The Learn phase of the [ADLC](adlc.md). When an agent gets something wrong,
fixing the code solves it once; fixing the harness stops it recurring. Every
failure is therefore classified and answered with a change to the harness.

## What counts as a failure

- a review finding of severity `blocker` or `major`
- a CI failure on an agent-authored pull request
- a human correction: "no, not like that", a rejected plan, a reverted commit
- a hook block that was wrong (false positive) or a harmful action that no
  hook caught (false negative)
- an agent that stopped to ask something the repository should have told it

## Classify, then fix in the right place

| Cause | Symptom | Fix | Where |
| --- | --- | --- | --- |
| Missing knowledge | The agent did not know a fact, convention or decision | Write it down once, where it will be loaded at the right moment | A doc under `docs/`, or a rule in `.claude/rules/` when it applies to particular files |
| Missing procedure | The agent knew the goal but did the steps wrong or in the wrong order | Add or correct the procedure | A skill in `.claude/skills/` |
| A must-always rule was broken | The instruction existed and was ignored | Make it deterministic | A hook, a permission rule or a CI check |
| Wrong tool access | The agent could do something it should not, or could not do something it needed | Change what it can reach | `permissions` in `.claude/settings.json`, an agent's `tools` list, sandbox settings |
| Wrong or stale instruction | The agent followed a document that was wrong | Correct or delete it | The document; then check for other copies |
| Unclear request | The task was ambiguous and the agent guessed | Improve intake | The issue template, the spec template, or the interview in `/plan-change` |

Choose the weakest fix that works. A sentence in a rule is cheaper than a
hook; a hook is warranted when the sentence already exists and was not
followed, or when one miss is costly.

Before adding anything, check whether an existing instruction covers the case
and was simply not loaded or not noticed. Moving or sharpening an existing
line beats adding a second one.

## Record why each component exists

A rule, skill or hook added from a failure says so in its commit message or
pull request: what went wrong, and how the component prevents it. That record
is what lets someone remove the component later with confidence.

## The eval set

Keep 20 to 50 tasks drawn from real failures and real work in this
repository. Each has a prompt, a starting commit and a way to judge the
result (tests that must pass, or a short rubric).

<!-- ADOPT: choose where the eval set lives, for example `evals/` or a separate repository, and who owns it. -->

- Add a case whenever a failure reveals a gap the harness now covers.
- Re-run the set before merging a change to `AGENTS.md`, the rules, a skill
  description or a hook, and when the model or tool version changes.
- Compare against the previous run. A harness change that fixes one case and
  breaks two is a regression.
- Run cases in a clean checkout so results do not depend on leftover state.

Without an eval set, changes to instructions are judged by impression, and
impressions favour whatever was read most recently.

## Prune

Every component costs context, latency or friction in every session. Remove
what no longer earns its place:

- a rule that restates what the linter or formatter already enforces
- an instruction newer tool versions follow without being told
- a hook pattern that has produced only false positives
- a skill nobody has invoked
- a document that duplicates another

Removal is a normal change: open a pull request, re-run the eval set, and say
which failure the component used to prevent and why that no longer applies.

## Routine

| Cadence | Action |
| --- | --- |
| Each failure | Classify it, land the harness fix with or right after the code fix |
| Each pull request touching the harness | `make agent-config-check`; re-run the eval set |
| Scheduled, automated | The `docs-gardening.yml` workflow checks documentation for staleness |
| Monthly <!-- ADOPT: set your cadence --> | `/audit-agent-config` for drift, dead rules and uncovered failures; `/garden-docs` for stale or orphaned pages; review the metrics below |

## Metrics worth tracking

| Metric | What it tells you | Source |
| --- | --- | --- |
| First-pass review success rate | Share of agent pull requests approved without a `blocker` or `major` finding; the headline number | Pull request reviews |
| Hook blocks by rule | Which guardrails fire; a rule that fires constantly points at missing guidance upstream | `.claude/scratch/hook-decisions.jsonl`: every deny, ask and block, and each stop-gate give-up and bypass, is appended there, per machine. Aggregate it yourself if you want it across the team |
| Rework commits per pull request | Commits pushed after the first review request | Git history |
| Time to green | From first push to passing CI | CI |
| Escalations per task | Questions a human had to answer; high means missing knowledge | Session transcripts |
| Stop-gate give-ups | Sessions that ended with `make verify-fast` still failing | `.claude/scratch/gate/` logs |

<!-- ADOPT: decide which of these you collect and where they are reported. -->

Track trends, not targets. A first-pass rate that climbs while rework falls
means the harness is absorbing the lessons; a flat rate after many added rules
means the rules are not being read. See
[golden principle 12](../golden-principles.md).
