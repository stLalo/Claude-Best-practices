# Contributing

The same rules apply to humans and AI agents. Agents get them from
[AGENTS.md](AGENTS.md); this page is the human entry point.

## Before you start

1. Set up: `make setup`, then `make verify-fast`
   ([local setup](docs/guides/local-setup.md)).
2. Decide the [risk tier](docs/workflow/risk-tiers.md) of your change. Tier 1
   and tier 2 changes start with a spec and a plan
   ([life cycle](docs/workflow/adlc.md)).
3. Work on a branch: `feat/…`, `fix/…`, `docs/…` or `chore/…`
   ([git workflow](docs/standards/git-workflow.md)).

## Making a change

- Write the test first and watch it fail
  ([testing](docs/standards/testing.md)).
- Follow the [coding standards](docs/standards/coding-standards.md) and the
  [comment standard](docs/standards/code-comments.md).
- Update docs in the same change
  ([documentation](docs/standards/documentation.md)).
- Run `make verify`, and `make test-functional` when behaviour visible to
  users changed.

## Pull requests

- Open as a draft and fill in every section of the template, with the
  commands you ran and their results.
- Reviews follow [REVIEW.md](REVIEW.md). Automated reviewers comment first; a
  human approves and merges.
- Keep pull requests small and focused. Split unrelated changes.

## Working with agents

- Brief an agent with the "Agent task" issue form: goal, acceptance criteria,
  where to look, boundaries.
- You are accountable for what you merge, whoever wrote it. Read the diff.
- When an agent gets something wrong, fix the configuration as well as the
  code ([learning loop](docs/workflow/learning-loop.md)).

## Changing the agent configuration

Changes under `.claude/`, `.github/`, `.mcp.json` or `scripts/agent-config/`
change what agents may do. They need code-owner review. Follow
[extending the agent configuration](docs/guides/extending-the-agent-config.md)
and run `make agent-config-check`.

## Security

Report vulnerabilities privately; see [SECURITY.md](SECURITY.md).
