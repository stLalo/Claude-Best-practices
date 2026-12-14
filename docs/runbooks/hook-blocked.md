# Runbook: a hook blocked an action

The hooks enforce the boundaries in `AGENTS.md`. When one fires it prints a
reason that says what to do instead. For an agent the rule is short: **read
the message, do what it says, and never weaken or route around a hook to get
past it.** If the hook seems wrong, stop and tell a human, with the evidence.

What each hook is and how it is wired: [hooks reference](../reference/hooks.md).

## Verdicts

| Verdict | Claude Code | Copilot in an editor or command line | Copilot cloud agent |
|---------|-------------|--------------------------------------|---------------------|
| `deny` | The call does not run; the reason goes to the agent | Same | Same |
| `ask` | A human is asked to approve the call | A human is asked | Nobody can be asked, so it is treated as a denial |
| `block` (after an edit, or at stop) | The agent is sent back to fix the problem | Reported to the agent as context | Reported as context; the stop gate blocks |

## By hook

| Hook | Typical message | What it means | What the agent does | What a human can do |
|------|-----------------|---------------|---------------------|---------------------|
| Command policy (`.claude/hooks/pre-bash.sh`) | "Direct pushes to a protected branch are not allowed", "Force-pushing can destroy other people's commits", "Environment files hold secrets", "Piping a download into a shell runs unreviewed code" | The shell command matched a pattern that is never right for an agent | Take the alternative in the message: push a feature branch, merge instead of forcing, read `.env.example`, download then inspect | Run the command yourself if it is truly intended |
| Command policy, `ask` | "This discards uncommitted work or rewrites history", "Publishing, deploying, merging or deleting remote resources", "changes agent governance files" | The command is sometimes right, but irreversible or outward-facing | Say what the command will do and why, then wait for the answer | Approve or decline the prompt |
| Path policy (`.claude/hooks/pre-file-access.sh`) | "holds secrets", "is key or credential material", "Lockfiles are written by the package manager", "is installed or generated output", "GENERATED from ..." | The file is secret, generated or owned by a tool | Work from `.env.example`; change the manifest and run the package manager; edit the source named in the marker, then `make sync-agent-config` | Provision secret values; nothing to approve |
| Path policy, `ask` | "is agent governance", "is outside the repository" | The edit changes a guardrail, or leaves the project | Explain the change and its reason; in the cloud agent, describe the proposed change in the pull request instead | Approve the prompt, then review as code owner |
| Secret scan (same adapter) | "The content matches a credential pattern" | Text being written looks like a real credential | Replace it with an environment lookup. If the value was real, tell the human so it can be rotated | Rotate the credential; add a pattern exception only with a test |
| Prompt guard (`.claude/hooks/prompt-guard.sh`) | "The prompt looks like it contains a credential, so it was not sent" | A pasted prompt contained a credential | Nothing; the prompt never arrived | Remove the secret, refer to it by variable name, rotate it if real |
| Post-edit (`.claude/hooks/post-edit.sh`) | "Placeholder comment instead of code", "Lint errors in ...", or advisory notes about comments | The file just written is incomplete, fails the linter or breaks the [comment standard](../standards/code-comments.md) | Fix the file now. Advisory notes are fixed unless there is a stated reason | Nothing |
| Stop gate (`.claude/hooks/stop-gate.sh`) | "make verify-fast failed (attempt 1 of 3). The work is not done until it passes." | The agent tried to finish with a failing gate | Read the log excerpt, fix the cause, try again. If the failure is unrelated to the change, stop and report it with the evidence | See "Stop gate" below |
| Read-only shell (`.claude/hooks/readonly-bash.sh`) | "This agent is read-only." | A reviewer tried to run something that writes or is not on its inspection list | Report what is needed to the coordinator | Nothing; the reviewer's independence depends on it |
| Write remit (`.claude/hooks/restrict-writes.sh`) | "This agent may only write under: ..." | A narrow-remit subagent tried to write outside its directories | List the needed change in its report for the coordinator | Nothing |
| Any guard | "this repository's hooks need jq" | `jq` is missing, so the payload cannot be inspected and the guard fails closed | Report it; do not try other tools | Install `jq`, then `make doctor` |

The Copilot adapters in `.github/hooks/scripts/` call the same policies and
give the same reasons.

## Is it a false positive?

The command policy matches text anywhere in a shell command; it does not
parse the shell. So a command that only *mentions* a blocked pattern is
blocked too. The common case: writing a document or a test through a shell
heredoc whose body contains a forced push or a hook-bypass flag. Write the
file with the edit tool instead; the path and secret policies then apply to
it, which is the check that fits.

Test a verdict by hand before concluding the rule is wrong:

```bash
.claude/hooks/policy/command-policy.sh "git push origin main"
.claude/hooks/policy/path-policy.sh write package-lock.json
.claude/hooks/policy/path-policy.sh read config/.env.local
printf '%s\n' 'const a = 1; // TODO: later' | .claude/hooks/policy/comment-policy.sh src/a.ts
```

The first line of output is the verdict, the rest is the reason.

## Seeing what fired

Every `deny` and `ask` from the pre-tool hooks of both tools is appended to
`.claude/scratch/hook-decisions.jsonl` (time, hook, verdict, reason), on the
machine where the session ran. So are Claude Code's post-edit and
prompt-guard blocks, and the stop gate's failures, give-ups and bypasses.
Advisory findings and Copilot's post-edit findings are not logged. The file
is not committed. The stop gate also keeps the full output of its last run.

```bash
jq -r '[.time, .hook, .verdict, .reason] | @tsv' .claude/scratch/hook-decisions.jsonl | tail -20
```

A rule that fires often points at missing guidance; a rule that fires wrongly
needs tightening. Both are inputs to `/audit-agent-config`.

## Fixing a rule that is wrong

1. Reproduce the verdict with the commands above.
2. Change the pattern in the policy script under `.claude/hooks/policy/`.
3. Add the case to `scripts/agent-config/tests/test_policies.sh`: the input
   that was wrongly blocked, with its expected verdict, and a neighbouring
   input that must stay blocked.
4. Run `make agent-config-check`.
5. Open a pull request. Policies are governance files, so the edit asks for
   approval and a code owner reviews it.

An agent proposes this change; it does not make it in the middle of a task in
order to proceed.

## Stop gate

- It runs `make verify-fast` (format check, lint, type check, unit tests)
  with a ten-minute limit when an agent tries to finish.
- It is skipped when the working tree is unchanged since the session started
  or since the last passing run, so read-only sessions are never held.
- The full output is in `.claude/scratch/gate/<session>.log`; the last 60
  lines are shown to the agent.
- A failure for an unchanged tree is reused for 15 seconds, so two tools
  running the gate for the same stop do not run the suite twice.
- After three consecutive failures (`AGENT_STOP_GATE_ATTEMPTS` changes the
  number) the gate gives up and lets the agent stop with a visible message
  that names the log. The work is not done; a human takes it from there.
- `AGENT_STOP_GATE=off` in the shell that starts the agent disables the gate.
  It is for a human exploring by hand, not for agents and not for CI, and
  each bypass is recorded in the decision log with the verdict `bypass`.

If the gate fails for reasons that predate the session (a broken default
branch), fix that first on its own branch; do not disable the gate.

## Escalate

Stop and ask a human when a hook blocks something the task needs and the
message offers no alternative, when the same block recurs after following its
advice, or when you believe a rule is wrong
([escalation and handoff](../workflow/escalation-and-handoff.md)). If a
guardrail was bypassed or weakened, follow the
[agent incident runbook](agent-incident.md).
