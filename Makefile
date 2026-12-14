# The command contract.
#
# Agents, hooks, skills and CI only ever call these targets. Each target
# delegates to scripts/dev/run.sh, which detects the stack or runs an override
# from scripts/dev/tasks/<task>.sh. See docs/guides/command-contract.md.

SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help
RUN := scripts/dev/run.sh

.PHONY: help doctor setup format format-check lint typecheck test test-functional \
        test-all build verify verify-fast docs-check agent-config-check \
        sync-agent-config security-scan

help: ## List the available targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "} {printf "  %-20s %s\n", $$1, $$2}'

doctor: ## Check that the tools the agent tooling needs are installed
	@scripts/dev/doctor.sh

setup: doctor ## Install dependencies and prepare a local environment
	@$(RUN) setup
	@if [ -f .env.example ] && [ ! -f .env ]; then cp .env.example .env && echo "Created .env from .env.example"; fi

format: ## Format all source files in place
	@$(RUN) format

format-check: ## Fail if any file is not formatted
	@$(RUN) format-check

lint: ## Run the linters
	@$(RUN) lint

typecheck: ## Run the static type checker
	@$(RUN) typecheck

test: ## Run the fast unit test suite (narrow with ARGS="path or filter")
	@$(RUN) test $(ARGS)

test-functional: ## Run functional (end-to-end) tests against a running system
	@$(RUN) test-functional $(ARGS)

test-all: test test-functional ## Run unit and functional tests

build: ## Build the project
	@$(RUN) build

verify-fast: format-check lint typecheck test ## Quick gate used by the Stop hook

verify: verify-fast agent-config-check docs-check ## Full definition-of-done gate; CI runs this

docs-check: ## Validate docs: internal links, orphan pages, stale paths
	@python3 scripts/agent-config/check_docs.py

agent-config-check: ## Validate agent configuration, check generated files for drift, test hook policies
	@python3 scripts/agent-config/validate.py
	@python3 scripts/agent-config/sync.py --check
	@bash scripts/agent-config/tests/test_policies.sh

sync-agent-config: ## Regenerate Copilot files from their Claude Code sources of truth
	@python3 scripts/agent-config/sync.py

security-scan: ## Scan the working tree for committed secrets
	@scripts/dev/secret-scan.sh
