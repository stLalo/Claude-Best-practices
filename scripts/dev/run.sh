#!/usr/bin/env bash
# Command-contract dispatcher.
#
# Every agent skill, hook and CI job calls `make <task>`, and the Makefile calls
# this script. That indirection is the point: agent configuration never names a
# package manager or test runner, so it stays identical across repositories.
#
# Resolution order for a task:
#   1. scripts/dev/tasks/<task>.sh, if present and executable (explicit override)
#   2. every stack detected at the repository root (Node, Python, Go, Rust)
#   3. nothing detected: SKIP with exit 0, or exit 3 when CONTRACT_STRICT=1
#
# Usage: scripts/dev/run.sh <task> [args...]
#        Extra args narrow a test run: `make test ARGS="tests/test_orders.py"`.
# Tasks: setup format format-check lint typecheck test test-functional build
#        format-file <path>   lint-file <path>

set -euo pipefail

task="${1:-}"
if [[ -z "$task" ]]; then
  echo "usage: scripts/dev/run.sh <task> [args...]" >&2
  exit 64
fi
shift
# Extra arguments are forwarded to the test runner by test and test-functional.
extra=("$@")

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

log() { printf '[contract:%s] %s\n' "$task" "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

# 1. Explicit override wins over detection.
override="scripts/dev/tasks/${task}.sh"
if [[ -x "$override" ]]; then
  log "using override $override"
  exec "$override" "$@"
fi

ran=0
mark_ran() { ran=1; }

# ---------------------------------------------------------------- Node -------
node_pm() {
  if [[ -f pnpm-lock.yaml ]]; then echo pnpm
  elif [[ -f yarn.lock ]]; then echo yarn
  elif [[ -f bun.lockb || -f bun.lock ]]; then echo bun
  else echo npm
  fi
}

node_has_script() {
  node -e 'const s=require("./package.json").scripts||{};process.exit(s[process.argv[1]]?0:1)' "$1" 2>/dev/null
}

# Runs the first package.json script that exists from the candidates given.
node_run_first() {
  local pm="$1"; shift
  local name
  for name in "$@"; do
    if node_has_script "$name"; then
      if [[ "$task" == test* && ${#extra[@]} -gt 0 ]]; then
        log "node: $pm run $name -- ${extra[*]}"
        "$pm" run "$name" -- "${extra[@]}"
      else
        log "node: $pm run $name"
        "$pm" run "$name"
      fi
      mark_ran
      return 0
    fi
  done
  log "node: no package.json script named: $*  (skipped)"
}

run_node() {
  local pm
  pm="$(node_pm)"
  case "$task" in
    setup)
      log "node: installing dependencies with $pm"
      case "$pm" in
        npm) if [[ -f package-lock.json ]]; then npm ci; else npm install; fi ;;
        pnpm) pnpm install --frozen-lockfile ;;
        yarn) yarn install --immutable 2>/dev/null || yarn install --frozen-lockfile ;;
        bun) bun install --frozen-lockfile ;;
      esac
      mark_ran ;;
    format) node_run_first "$pm" format ;;
    format-check) node_run_first "$pm" format:check format-check ;;
    lint) node_run_first "$pm" lint ;;
    typecheck) node_run_first "$pm" typecheck type-check tsc ;;
    test) node_run_first "$pm" test:unit test ;;
    test-functional) node_run_first "$pm" test:functional test:e2e test:integration ;;
    build) node_run_first "$pm" build ;;
  esac
}

# -------------------------------------------------------------- Python -------
py_prefix() {
  if [[ -f uv.lock ]] && have uv; then echo "uv run"
  elif [[ -f poetry.lock ]] && have poetry; then echo "poetry run"
  else echo ""
  fi
}

py() {
  local prefix
  prefix="$(py_prefix)"
  log "python: ${prefix:+$prefix }$*"
  # shellcheck disable=SC2086  # prefix is intentionally word-split ("uv run").
  $prefix "$@"
  mark_ran
}

run_python() {
  case "$task" in
    setup)
      if [[ -f uv.lock ]] && have uv; then log "python: uv sync"; uv sync; mark_ran
      elif [[ -f poetry.lock ]] && have poetry; then log "python: poetry install"; poetry install; mark_ran
      elif [[ -f requirements-dev.txt ]]; then py python3 -m pip install -r requirements-dev.txt
      elif [[ -f requirements.txt ]]; then py python3 -m pip install -r requirements.txt
      elif [[ -f pyproject.toml ]]; then py python3 -m pip install -e ".[dev]"
      fi ;;
    format) py ruff format . ;;
    format-check) py ruff format --check . ;;
    lint) py ruff check . ;;
    typecheck)
      if grep -q '^\[tool\.mypy\]' pyproject.toml 2>/dev/null || [[ -f mypy.ini ]]; then py mypy .
      elif [[ -f pyrightconfig.json ]] || grep -q '^\[tool\.pyright\]' pyproject.toml 2>/dev/null; then py pyright
      else log "python: no mypy or pyright configuration (skipped)"
      fi ;;
    test)
      if [[ ${#extra[@]} -gt 0 ]]; then py pytest "${extra[@]}"
      elif [[ -d tests/functional ]]; then py pytest --ignore=tests/functional
      else py pytest
      fi ;;
    test-functional)
      if [[ ${#extra[@]} -gt 0 ]]; then py pytest "${extra[@]}"
      elif [[ -d tests/functional ]]; then py pytest tests/functional
      else log "python: no tests/functional directory (skipped)"
      fi ;;
    build)
      if grep -q '^\[build-system\]' pyproject.toml 2>/dev/null; then py python3 -m build
      else log "python: no [build-system] in pyproject.toml (skipped)"
      fi ;;
  esac
}

# ------------------------------------------------------------------ Go -------
run_go() {
  case "$task" in
    setup) log "go: go mod download"; go mod download; mark_ran ;;
    format) log "go: gofmt -w ."; gofmt -w .; mark_ran ;;
    format-check)
      log "go: gofmt -l ."
      local unformatted
      unformatted="$(gofmt -l .)"
      mark_ran
      if [[ -n "$unformatted" ]]; then
        printf 'Files need gofmt:\n%s\n' "$unformatted" >&2
        return 1
      fi ;;
    lint)
      if have golangci-lint; then log "go: golangci-lint run"; golangci-lint run
      else log "go: go vet ./..."; go vet ./...
      fi
      mark_ran ;;
    typecheck|build) log "go: go build ./..."; go build ./...; mark_ran ;;
    test)
      if [[ ${#extra[@]} -gt 0 ]]; then log "go: go test ${extra[*]}"; go test "${extra[@]}"
      else log "go: go test ./..."; go test ./...
      fi
      mark_ran ;;
    test-functional) log "go: go test -tags=functional ./..."; go test -tags=functional ./...; mark_ran ;;
  esac
}

# ---------------------------------------------------------------- Rust -------
run_rust() {
  case "$task" in
    setup) log "rust: cargo fetch"; cargo fetch; mark_ran ;;
    format) log "rust: cargo fmt"; cargo fmt; mark_ran ;;
    format-check) log "rust: cargo fmt --check"; cargo fmt --check; mark_ran ;;
    lint) log "rust: cargo clippy"; cargo clippy --all-targets -- -D warnings; mark_ran ;;
    typecheck) log "rust: cargo check"; cargo check --all-targets; mark_ran ;;
    test)
      if [[ ${#extra[@]} -gt 0 ]]; then log "rust: cargo test ${extra[*]}"; cargo test "${extra[@]}"
      else log "rust: cargo test"; cargo test
      fi
      mark_ran ;;
    test-functional)
      if [[ -f tests/functional.rs || -d tests/functional ]]; then
        log "rust: cargo test --test functional"; cargo test --test functional; mark_ran
      else
        log "rust: no tests/functional target (skipped)"
      fi ;;
    build) log "rust: cargo build"; cargo build; mark_ran ;;
  esac
}

# ------------------------------------------------- Single-file fast path -----
# Used by the post-edit hook: format or lint exactly one file, quickly, using
# only tools that are already installed. Unknown file types are a no-op.
local_bin() {
  if [[ -x "node_modules/.bin/$1" ]]; then echo "node_modules/.bin/$1"
  elif have "$1"; then echo "$1"
  fi
}

run_file_task() {
  local file="${1:-}"
  [[ -n "$file" && -f "$file" ]] || return 0
  local tool
  case "$file" in
    *.js|*.jsx|*.ts|*.tsx|*.mjs|*.cjs|*.json|*.css|*.scss|*.md|*.yml|*.yaml|*.html|*.vue|*.svelte)
      if [[ "$task" == format-file ]]; then
        tool="$(local_bin prettier)"
        # Prettier only when the project opted in, so we never reformat a repo that does not use it.
        if [[ -n "$tool" ]] && compgen -G ".prettierrc*" >/dev/null; then "$tool" --write --log-level warn "$file"; fi
      else
        case "$file" in *.js|*.jsx|*.ts|*.tsx|*.mjs|*.cjs|*.vue|*.svelte)
          tool="$(local_bin eslint)"
          if [[ -n "$tool" ]] && compgen -G "eslint.config.*" >/dev/null; then "$tool" --no-warn-ignored "$file"; fi ;;
        esac
      fi ;;
    *.py)
      tool="$(local_bin ruff)"
      if [[ -n "$tool" ]]; then
        if [[ "$task" == format-file ]]; then "$tool" format --quiet "$file"; else "$tool" check --quiet "$file"; fi
      fi ;;
    *.go)
      if have gofmt && [[ "$task" == format-file ]]; then gofmt -w "$file"; fi ;;
    *.rs)
      if have rustfmt && [[ "$task" == format-file ]]; then
        # rustfmt on a single file does not read the edition from Cargo.toml.
        edition="$(sed -nE 's/^edition[[:space:]]*=[[:space:]]*"([0-9]+)".*/\1/p' Cargo.toml 2>/dev/null | head -n 1)"
        rustfmt --edition "${edition:-2021}" "$file"
      fi ;;
    *.sh)
      if [[ "$task" == lint-file ]] && have shellcheck; then shellcheck "$file"; fi ;;
  esac
}

case "$task" in
  format-file|lint-file)
    run_file_task "$@"
    exit $?
    ;;
  setup|format|format-check|lint|typecheck|test|test-functional|build) ;;
  *)
    echo "unknown task: $task" >&2
    exit 64
    ;;
esac

# 2. Run the task for every detected stack.
detected=()
if [[ -f package.json ]]; then detected+=(node); fi
if [[ -f pyproject.toml || -f requirements.txt || -f setup.py ]]; then detected+=(python); fi
if [[ -f go.mod ]]; then detected+=(go); fi
if [[ -f Cargo.toml ]]; then detected+=(rust); fi

for stack in "${detected[@]:-}"; do
  case "$stack" in
    node) run_node ;;
    python) run_python ;;
    go) run_go ;;
    rust) run_rust ;;
  esac
done

# 3. Nothing ran: say so loudly. A silent pass would look like a green check.
if [[ "$ran" -eq 0 ]]; then
  if [[ "${CONTRACT_STRICT:-0}" == "1" ]]; then
    log "FAIL: nothing ran (stacks detected: ${detected[*]:-none}). Add $override or configure the stack."
    exit 3
  fi
  log "SKIP: nothing to run (stacks detected: ${detected[*]:-none}). Add $override to define this task."
fi
