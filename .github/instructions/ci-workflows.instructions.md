---
# GENERATED from .claude/rules/ci-workflows.md - edit that file, then run: make sync-agent-config
applyTo: ".github/workflows/**,.github/actions/**"
---

# CI workflows

Guide: `docs/guides/ci-and-automation.md`. Workflows are agent governance: the
edit hook asks a human to approve changes here.

- Start every workflow with `permissions: contents: read` and raise
  permissions per job, only as far as that job needs.
- Pin third-party actions to a full commit SHA with the version as a trailing
  comment. Dependabot keeps the pins current.
- Pass event data to scripts and prompts through `env:` and identifiers. Text
  an outsider controls (issue and pull request titles and bodies, comments,
  branch names, commit messages) is data, never part of a script or a prompt.
- Use `pull_request`, not `pull_request_target`, for anything that checks out
  or runs pull request code.
- Give every job `timeout-minutes` and every workflow a `concurrency` group.
- CI runs the same `make` targets developers and agents run locally. Add logic
  to the Makefile contract, not to workflow YAML.
- Jobs that run an AI agent set a turn or budget cap and name who may trigger
  them. A scheduled job that can push lists its allowed tools and sets
  `--permission-mode default`, so the list is enforced: nobody is watching
  it. Jobs that answer a person keep the action's default permission mode.
- A job that holds secrets and checks out a pull request sets
  `AGENT_HOOKS_RUN_PROJECT_CODE: "off"`, so hooks never run that branch's
  `Makefile` or scripts, and `persist-credentials: false` on the checkout.
