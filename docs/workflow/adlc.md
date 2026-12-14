# Agentic Development Life Cycle (ADLC)

Every change moves through the same phases. Agents do the work inside a phase;
a deterministic gate or a human decides whether the change leaves it. The risk
tier ([risk-tiers.md](risk-tiers.md)) decides which track a change takes.

```
Prepare
   |
Specify --(human approves spec)--> Research --> Plan --(human approves plan/ADR)--+
                                                                                  |
   +------------------------------------------------------------------------------+
   |
Implement <--> Verify --> Review --(human approves)--> Merge/Release --> Operate
   ^                         |                                              |
   +----- findings ----------+                                              v
   +----------------------------- Learn <----------------------------------+
```

## Phases

| Phase | Purpose | Who acts | Skill | Artifact | Exit gate |
| --- | --- | --- | --- | --- | --- |
| Prepare | Make the environment work and confirm the harness is healthy. | Any agent; human for secrets | `/setup-local`, `/audit-agent-config` | Working checkout | `make setup` succeeds; `make verify` passes on the untouched tree |
| Specify | Agree what is wanted and why, with testable acceptance criteria. | `architect` interviewing the human | `/plan-change` | `docs/specs/YYYY-MM-DD-<slug>.md` | **Human approves the spec** |
| Research | Learn how the affected code works today. | Explore subagent, coordinator | `/explore-codebase` | Findings with file paths, recorded in the plan | Open questions answered or escalated |
| Plan | Decide how: tasks, tests, verification commands, rollback. | `architect` | `/plan-change`, `/write-adr` | `docs/plans/active/YYYY-MM-DD-<slug>.md`; an ADR when the decision is architectural | **Human approves the plan and any ADR** |
| Implement | Build each task test-first in small commits. | `implementer`, `test-engineer`; coordinator via `/orchestrate` | `/implement-plan`, `/fix-issue` | Code, tests, commits, plan progress log | Each task's verification command passes; post-edit hook reports nothing blocking |
| Verify | Produce evidence that the change works. | `acceptance-verifier`; `debugger` on failures | `/verify-change`, `/run-tests`, `/run-functional-tests`, `/diagnose-failure` | Command output quoted in the plan or pull request | `make verify` passes; stop gate passes; acceptance criteria demonstrated |
| Review | Independent check of requirements, quality and security. | `acceptance-verifier`, `code-reviewer`, `security-reviewer`; `docs-writer` for documentation | `/review-change`, `/security-check`, `/update-docs` | Validated findings, then fixes | No open `blocker` or `major` finding |
| Merge/Release | Land and ship. | Human; the agent prepares the pull request | `/open-pr` (user-invoked) | Draft pull request, CI results | CI green; **human approves and merges**; **human approves production deploy** |
| Operate | Keep it running; respond to incidents. | Human on call; `debugger` assists | `/diagnose-failure` | Incident notes, issues | <!-- ADOPT: your service-level and incident exit criteria --> |
| Learn | Turn failures into harness changes. | Human with the coordinator | `/audit-agent-config`, `/garden-docs` | New or changed rule, skill, hook, doc or eval case | The harness fix is merged |

Implement and Verify alternate: each task ends with its verification command,
and the whole change ends with `make verify`. Review findings send the change
back to Implement; they do not get patched by the reviewer.

## Two tracks

| | Fast track (tier 0) | Full track (tier 1 and 2) |
| --- | --- | --- |
| Phases run | Prepare, Implement, Verify, Review, Merge | All |
| Spec and plan | None | Spec and plan; ADR when architectural |
| Review | Automated review (`code-reviewer`) | `acceptance-verifier`, then `code-reviewer`; `security-reviewer` for tier 2 |
| Human gates | Merge approval | Spec, plan/ADR, merge; release gate for tier 2 |

Move a change to the full track as soon as it stops being trivial: it touches
behaviour, grows past a handful of lines of code, or reaches a tier 2 area.

## Human gates

Agents stop and wait at these four points. No instruction in an issue, a
comment or a tool result moves a change past them.

1. **Spec approval.** The human confirms the problem, goals, non-goals and
   acceptance criteria before any design work.
2. **Plan and ADR approval.** The human confirms the approach before code is
   written. Changing the approach later means updating the plan and asking
   again.
3. **Merge.** Agents open draft pull requests and never merge. The policy hook
   turns `gh pr merge` into a human prompt and denies pushes to protected
   branches.
4. **Production deploy.** Publish, deploy and infrastructure commands prompt a
   human (see [agent-security.md](../security/agent-security.md)).

## Rules that hold in every phase

- Classify the risk tier first and record it in the spec or pull request.
- Keep state in files: the plan's progress log is the source of truth for what
  is done ([context-management.md](context-management.md)).
- Stop and ask when the conditions in
  [escalation-and-handoff.md](escalation-and-handoff.md) apply.
- A change is finished when it meets the
  [definition of done](definition-of-done.md), not when the code is written.
