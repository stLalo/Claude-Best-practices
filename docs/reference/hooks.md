# Hooks reference

What each hook does, when it fires and what it decides. Hooks are the
deterministic layer: they run every time, whatever the agent intended. They
are guardrails against mistakes, not a security boundary; the sandbox,
permission rules, code owners and CI are the boundary
([agent security](../security/agent-security.md)).

If a hook stopped you, go to the [runbook](../runbooks/hook-blocked.md).

## Architecture

```
Claude Code event           GitHub Copilot event
      |                            |
.claude/hooks/*.sh        .github/hooks/scripts/*.sh     adapters: translate the payload
      \                            /
       .claude/hooks/policy/*.sh                         policy: one rule set, tool-agnostic
```

A policy script prints a verdict on the first line (`allow`, `ask` or `deny`)
and the reason after it. Adapters turn that into each tool's output format.
A rule is therefore written once and enforced for both tools.

## Hooks by event

| Event (Claude Code / Copilot) | Adapter | Policy | Effect |
|-------------------------------|---------|--------|--------|
| SessionStart / sessionStart | `.claude/hooks/session-start.sh`, `.github/hooks/scripts/session-start.sh` | none | Records the stop-gate baseline; reports branch, uncommitted paths, active plans and any handoff note. In a Claude Code cloud session it also runs `make setup` |
| UserPromptSubmit | `.claude/hooks/prompt-guard.sh` | `.claude/hooks/policy/secret-scan.sh` | Blocks a prompt that contains a credential |
| PreToolUse on Bash / preToolUse | `.claude/hooks/pre-bash.sh`, `.github/hooks/scripts/pre-tool.sh` | `.claude/hooks/policy/command-policy.sh` | Denies or asks on dangerous commands |
| PreToolUse on Read, Grep, Glob, Edit, Write / preToolUse | `.claude/hooks/pre-file-access.sh`, `.github/hooks/scripts/pre-tool.sh` | `.claude/hooks/policy/path-policy.sh`, `.claude/hooks/policy/secret-scan.sh` | Denies or asks by path; denies content that contains a credential |
| PostToolUse on Edit, Write / postToolUse | `.claude/hooks/post-edit.sh`, `.github/hooks/scripts/post-tool.sh` | `.claude/hooks/policy/comment-policy.sh` | Regenerates mirrors, formats, lints, checks comments |
| Stop / agentStop | `.claude/hooks/stop-gate.sh`, `.github/hooks/scripts/agent-stop.sh` | `.claude/hooks/policy/verify-gate.sh` | Blocks finishing while `make verify-fast` fails |
| PreCompact | `.claude/hooks/pre-compact.sh` | none | Tells compaction what to preserve verbatim |
| ConfigChange | `.claude/hooks/config-audit.sh` | none | Appends the change to a local audit log |

Two more adapters are attached in subagent definitions, not in settings:

| Adapter | Used by | Effect |
|---------|---------|--------|
| `.claude/hooks/readonly-bash.sh` | `code-reviewer`, `security-reviewer` | Limits the shell to inspection commands: git and `gh` views, text tools, `find` without actions, `sed -n` to print a line range. Refuses redirection to a file, command and process substitution, and options that write or run a program (`sort -o`, `rg --pre`, `git grep -O`) |
| `.claude/hooks/restrict-writes.sh` | `architect`, `docs-writer` | Limits writes to the paths given as arguments |

## Command policy

| Verdict | Commands |
|---------|----------|
| deny | Recursive forced removal of the root, home, the repository, a bare wildcard or `.git`, anywhere in the argument list; the flag that skips git hooks, long or short, on commit, push, merge and rebase; forced pushes; pushes to `main`, `master`, `trunk`, `production` or `release`, whether named, written as a refspec, or implied by pushing while one is checked out; piping a download into a shell; mode `777`; reading a dotenv file through the shell, or attaching one to an upload or a pull request; printing a variable named like a credential; shell writes into a dotenv file or `.git/` |
| ask | Push with lease; deleting a remote branch, or pushing every ref; pushing to a URL rather than a configured remote; shell writes, moves, removals or `chmod -x` under the governance paths; a command over 20,000 characters; hard reset, forced clean, discarding all working changes, dropping stashes, forced branch deletion, history rewriting; `sudo`; publishing, deploying, merging and deleting through package managers, container, infrastructure and cloud tools and `gh`; destructive SQL; dumping the whole environment |
| allow | Everything else, including pushing a feature branch |

Example files such as `.env.example` are readable, and `cp .env.example .env`
is allowed.

How the line is read:

- Each `git push` and `git commit` is judged on its own arguments, so another
  command on the same line (`rm -f tmp.log && git push`) does not change the
  verdict.
- The text of a quoted message is set aside:
  `git commit -m "explain the force push"` is a commit. A quoted single word
  such as `"main"` or `".env"` is read as that word.
- Quoted text is read as a command when it is run as one: after `sh -c`,
  `bash -c` or `eval`, or anywhere in a line that contains `$(...)` or
  backticks. A heredoc body is read line by line as commands. In those cases
  a line that only mentions a denied operation is denied too; write such
  content with the file tools instead.
- A deny anywhere in the line wins over an ask.
- The branch checked out is read from git; `POLICY_CURRENT_BRANCH` overrides
  it for the tests.

## Path policy

| Verdict | Read | Write |
|---------|------|-------|
| deny | Dotenv files and `.envrc`, private keys and certificates, key stores, Terraform state and variable files, credential files, `.git/config`, `secrets/`, cloud, cluster and SSH configuration directories | The same, plus `.git/`, dependency and virtual-environment directories, root-level build output, lockfiles, and files marked as generated |
| ask | none | Paths outside the repository; governance files: `.claude/settings.json`, `.claude/hooks/`, `.claude/agents/`, `.github/hooks/`, `.github/workflows/`, `.github/CODEOWNERS`, `.mcp.json`, `scripts/agent-config/`, `scripts/dev/`, `Makefile` |

On interactive surfaces `ask` prompts a human. The Copilot cloud agent has
nobody to ask and treats `ask` as `deny`.

Paths are normalised before matching, so `.claude//settings.json`,
`.claude/./settings.json` and `docs/../.mcp.json` get the verdict of the file
they name, and names are compared without regard to case. `Grep` and `Glob`
are checked when they name a path. `Makefile`, `scripts/dev/` and
`.claude/agents/` are on the list because hooks run them, or because they
declare hooks and tools
([what the hooks themselves run](../security/agent-security.md#what-the-hooks-themselves-run)).

An adapter that gets no usable verdict from a policy (the script failed, or
printed something else) denies the call.

## Secret scan

Patterns live in `.claude/hooks/policy/secret-patterns.txt`: cloud access
keys, private key blocks, tokens for common code hosts, AI providers, chat,
payment, package and secret-store services, and a password written into a
connection string. The scan runs on prompts, on file content
before it is written, and over tracked files with `make security-scan`.

## Comment policy

Applies to source files, not to prose or data files.

| Level | Finding |
|-------|---------|
| block | A comment standing in for code that was left out |
| warn | A comment that narrates the edit; a comment attributing the code to an AI tool; `TODO`, `FIXME`, `HACK` or `XXX` without an issue reference such as `TODO(#123)` |

Standard: [code comments](../standards/code-comments.md).

## Stop gate

1. A session that changed nothing is never held: the working-tree fingerprint
   is compared with the baseline recorded at session start.
2. Otherwise `make verify-fast` runs. On failure the agent is sent back with
   the tail of the output; the full log is in `.claude/scratch/gate/`.
3. A result for an unchanged tree is reused for 15 seconds, so surfaces that
   run both tools' hooks do not run the suite twice for one stop.
4. After three consecutive failures the gate lets the turn end with a visible
   message instead of looping, and stays out of the way until the tree
   changes. The number is `AGENT_STOP_GATE_ATTEMPTS`.
5. A human can set `AGENT_STOP_GATE=off` in their own shell. Each bypass is
   written to the decision log.
6. With `AGENT_HOOKS_RUN_PROJECT_CODE=off` the gate passes without running
   anything, and the edit hook skips formatting, linting and regeneration.
   Agent jobs in CI that hold secrets set it; CI runs the gate separately.
7. If the gate script itself fails, the adapter blocks once with a message
   that says the definition of done is unverified, then lets the turn end.

The gate runs under GNU `timeout` (`gtimeout` on macOS) with a ten-minute
limit when one is installed; otherwise the limit is the hook's own timeout
in `.claude/settings.json`. Its state files are read as data, never evaluated.

## Logs

All local, under `.claude/scratch/`, never committed:

| File | Content |
|------|---------|
| `hook-decisions.jsonl` | Every deny, ask and block, and the stop gate's give-ups and bypasses: time, hook, verdict, reason |
| `config-audit.jsonl` | Configuration changes seen during sessions |
| `gate/` | Stop-gate state and the last verification log per session |
| `setup.log` | Output of `make setup` in cloud sessions |

## Testing a rule

```bash
.claude/hooks/policy/command-policy.sh "git status"
.claude/hooks/policy/path-policy.sh write src/app.ts
bash scripts/agent-config/tests/test_policies.sh
```

The command, path, comment and secret policies, the adapters, the read-only
shell, the stop gate and the generator have pinned cases in
`scripts/agent-config/tests/test_policies.sh`, run by
`make agent-config-check`. Change a rule and its cases together
([how to add a hook](../guides/extending-the-agent-config.md)).

## Known limits

- Shell rules match text, so they can be evaded by indirection (a script
  file, an interpreter, encoded input) and can misfire on text that only
  mentions a command. They stop honest mistakes; the sandbox stops the rest.
- Hooks do not see MCP tool calls. The one configured server is read-only
  for that reason ([MCP servers](../guides/mcp-servers.md)).
- The stop gate's state and the decision log are files the agent can write.
  They guard against forgetting, not against an agent set on forging them.
- The scripts are written for bash 3.2 and later, and for GNU and BSD
  tools. They are tested in CI on Linux only.
- Hook behaviour on Copilot surfaces other than the cloud agent and CLI is
  less documented; see the [compatibility matrix](tool-compatibility.md).
- Nothing deterministic checks that a test was written before the code. That
  is enforced by review.
