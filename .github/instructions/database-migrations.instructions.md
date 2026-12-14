---
# GENERATED from .claude/rules/database-migrations.md - edit that file, then run: make sync-agent-config
applyTo: "**/migrations/**,**/migrate/**,**/*.sql"
---

# Database migrations

Migrations are a high-risk tier (see `docs/workflow/risk-tiers.md`): a human
approves them before merge.

- Add a new migration; leave applied migrations unchanged.
- Make each migration backward compatible with the version of the application
  that is currently deployed: add before you remove, and split
  rename-or-drop into expand, migrate, contract across releases.
- Provide the reverse migration, or state in the file why the change cannot be
  reversed and what the rollback procedure is.
- Guard long-running operations on large tables (index builds, backfills,
  rewrites) so they do not take blocking locks; batch backfills.
- Run the migration up, down and up again against a local database before
  proposing it, and include the output in the pull request.
