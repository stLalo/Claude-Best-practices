#!/usr/bin/env python3
"""Validate the repository's agent configuration.

Checks what a broken configuration would otherwise only reveal at runtime, in
the middle of an agent's work: JSON that does not parse, a hook script that is
missing or not executable, a skill that shadows a built-in command, a reviewer
that has quietly gained write access, an instruction file grown past the size
agents follow reliably.

Exit status is 1 when any error is found. Warnings do not fail the run.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import frontmatter  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]

# Built-in Claude Code commands and bundled skills. A project skill with one
# of these names would shadow it or be shadowed, depending on the surface.
RESERVED_SKILL_NAMES = {
    "agents", "batch", "bug", "claude-api", "clear", "code-review", "compact",
    "config", "context", "cost", "debug", "doctor", "export", "help", "hooks",
    "init", "login", "logout", "loop", "mcp", "memory", "model", "permissions",
    "plugin", "pr-comments", "release-notes", "resume", "review", "rewind",
    "run", "security-review", "simplify", "status", "statusline", "verify",
}

SKILL_KEYS = {
    "name", "description", "when_to_use", "argument-hint", "arguments",
    "disable-model-invocation", "user-invocable", "allowed-tools",
    "disallowed-tools", "model", "effort", "context", "agent", "background",
    "hooks", "paths", "shell", "license", "metadata",
}

AGENT_KEYS = {
    "name", "description", "tools", "disallowedTools", "model",
    "permissionMode", "maxTurns", "skills", "mcpServers", "hooks", "memory",
    "background", "omitClaudeMd", "effort", "isolation", "color",
    "initialPrompt",
}

KNOWN_TOOLS = {
    "Read", "Grep", "Glob", "Edit", "Write", "NotebookEdit", "Bash", "Agent",
    "WebFetch", "WebSearch", "TodoWrite", "Skill", "ToolSearch",
}

# Agents whose independence depends on being unable to change the code.
READ_ONLY_AGENTS = {"code-reviewer", "security-reviewer", "acceptance-verifier"}
# Reviewers inspect; they never run the project. The verifier runs the checks,
# so its shell is not restricted to inspection.
INSPECT_ONLY_AGENTS = {"code-reviewer", "security-reviewer"}
WRITE_TOOLS = {"Edit", "Write", "NotebookEdit"}

# Line budgets. Instruction files are loaded into every session; beyond these
# sizes adherence drops and the file should delegate to docs/ instead.
LINE_LIMITS = {"AGENTS.md": 150, "CLAUDE.md": 60, ".github/copilot-instructions.md": 80}
SKILL_LINE_LIMIT = 500
DESCRIPTION_LIMIT = 1024
LISTING_LIMIT = 1536

errors: list[str] = []
warnings: list[str] = []


def error(path: Path | str, message: str) -> None:
    errors.append(f"{rel(path)}: {message}")


def warn(path: Path | str, message: str) -> None:
    warnings.append(f"{rel(path)}: {message}")


def rel(path: Path | str) -> str:
    if isinstance(path, Path):
        try:
            return path.relative_to(ROOT).as_posix()
        except ValueError:
            return str(path)
    return path


def load_json(path: Path) -> object | None:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        error(path, f"not valid JSON ({exc})")
        return None


def script_from_command(command: str) -> Path | None:
    """Resolve the script a hook command runs, when it lives in this repo."""
    cleaned = command.replace('"', "").replace("'", "")
    cleaned = re.sub(r"\$\{CLAUDE_PROJECT_DIR(:-[^}]*)?\}|\$CLAUDE_PROJECT_DIR", str(ROOT), cleaned)
    first = cleaned.split()[0] if cleaned.split() else ""
    if not first:
        return None
    if first.startswith(str(ROOT)):
        return Path(first)
    if first.startswith(("./", ".claude/", ".github/", "scripts/")):
        return ROOT / first
    return None


def check_script(owner: Path, command: str) -> None:
    script = script_from_command(command)
    if script is None:
        return
    if not script.is_file():
        error(owner, f"hook command points to a missing script: {rel(script)}")
    elif not os.access(script, os.X_OK):
        error(owner, f"hook script is not executable (chmod +x): {rel(script)}")


def check_settings() -> None:
    path = ROOT / ".claude" / "settings.json"
    if not path.is_file():
        error(path, "missing")
        return
    data = load_json(path)
    if not isinstance(data, dict):
        return
    for event, groups in (data.get("hooks") or {}).items():
        for group in groups:
            if "matcher" in group and not isinstance(group["matcher"], str):
                error(path, f"hooks.{event}: matcher must be a string")
            for hook in group.get("hooks", []):
                if hook.get("type") == "command":
                    check_script(path, hook.get("command", ""))
    permissions = data.get("permissions") or {}
    mode = permissions.get("defaultMode")
    if mode in ("bypassPermissions", "auto"):
        error(path, f"permissions.defaultMode '{mode}' is ignored in project settings and must not be committed")
    deny = " ".join(permissions.get("deny") or [])
    if ".env" not in deny:
        error(path, "permissions.deny must keep a rule that blocks reading .env files")
    text = path.read_text(encoding="utf-8")
    if re.search(r"(sk-ant-|ghp_|github_pat_|AKIA[0-9A-Z]{16})", text):
        error(path, "looks like it contains a credential")


def check_mcp() -> None:
    path = ROOT / ".mcp.json"
    if not path.is_file():
        return
    data = load_json(path)
    if not isinstance(data, dict):
        return
    for name, server in (data.get("mcpServers") or {}).items():
        blob = json.dumps(server)
        for match in re.finditer(
            r'"(Authorization|[A-Za-z0-9_-]*(?:token|key|secret|password)[A-Za-z0-9_-]*)":\s*"([^"]*)"', blob, re.I
        ):
            if "${" not in match.group(2):
                error(path, f"server '{name}': '{match.group(1)}' must come from an environment variable (${{VAR}}), not a literal")
        if re.search(r"://[^/@\s\"$]+:[^/@\s\"$]+@", blob):
            error(path, f"server '{name}': a URL carries a user name and password; use a header with ${{VAR}}")
        args = [str(a) for a in (server.get("args") or [])] if isinstance(server, dict) else []
        for flag, value in zip(args, args[1:]):
            if flag.startswith("-") and re.search(r"(token|key|secret|password)", flag, re.I) and "${" not in value:
                error(path, f"server '{name}': the value after '{flag}' must come from an environment variable (${{VAR}})")


def check_copilot_hooks() -> None:
    hooks_dir = ROOT / ".github" / "hooks"
    for path in sorted(hooks_dir.glob("*.json")):
        data = load_json(path)
        if not isinstance(data, dict):
            continue
        if data.get("version") != 1:
            error(path, "expected \"version\": 1")
        for event, entries in (data.get("hooks") or {}).items():
            for entry in entries:
                command = entry.get("bash") or entry.get("command") or ""
                check_script(path, command)
                if not command:
                    error(path, f"hooks.{event}: entry has no 'bash' command")


def check_rules() -> None:
    for path in sorted((ROOT / ".claude" / "rules").glob("*.md")):
        meta, body = frontmatter.read(path)
        paths = frontmatter.as_list((meta or {}).get("paths"))
        if not paths:
            error(path, "rule has no 'paths': unscoped guidance belongs in AGENTS.md or docs/")
        for pattern in paths:
            if "{" in pattern:
                error(path, f"pattern '{pattern}' uses brace expansion, which Copilot's applyTo does not support; list the patterns separately")
        for key in meta or {}:
            if key != "paths":
                warn(path, f"front matter key '{key}' is ignored by Claude Code rules")
        if not body.strip():
            error(path, "rule has no body")


def check_skills() -> None:
    names: set[str] = set()
    skills_dir = ROOT / ".claude" / "skills"
    for directory in sorted(p for p in skills_dir.iterdir() if p.is_dir()) if skills_dir.is_dir() else []:
        path = directory / "SKILL.md"
        if not path.is_file():
            error(directory, "skill directory has no SKILL.md")
            continue
        meta, body = frontmatter.read(path)
        if meta is None:
            error(path, "missing front matter")
            continue
        name = str(meta.get("name", ""))
        if name != directory.name:
            error(path, f"name '{name}' must match its directory '{directory.name}'")
        if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", name) or len(name) > 64:
            error(path, "name must be lowercase letters, digits and hyphens, at most 64 characters")
        if name in RESERVED_SKILL_NAMES:
            error(path, f"name '{name}' collides with a built-in command or bundled skill")
        if name in names:
            error(path, f"duplicate skill name '{name}'")
        names.add(name)
        description = str(meta.get("description", ""))
        if not description:
            error(path, "missing description (it is how the agent decides to load the skill)")
        elif len(description) > DESCRIPTION_LIMIT:
            error(path, f"description is {len(description)} characters; keep it under {DESCRIPTION_LIMIT}")
        if len(description) + len(str(meta.get("when_to_use", ""))) > LISTING_LIMIT:
            error(path, f"description plus when_to_use exceed {LISTING_LIMIT} characters and will be truncated")
        if description and not re.search(r"\b[Uu]se\b|\b[Rr]un\b", description):
            warn(path, "description should say when to use the skill, not only what it does")
        for key in meta:
            if key not in SKILL_KEYS:
                warn(path, f"unknown front matter key '{key}'")
        lines = path.read_text(encoding="utf-8").count("\n")
        if lines > SKILL_LINE_LIMIT:
            error(path, f"{lines} lines; move detail into reference files (limit {SKILL_LINE_LIMIT})")
        if not body.strip():
            error(path, "skill has no body")


def check_agents() -> None:
    agents_dir = ROOT / ".claude" / "agents"
    for path in sorted(agents_dir.glob("*.md")):
        meta, body = frontmatter.read(path)
        if meta is None:
            error(path, "missing front matter")
            continue
        name = str(meta.get("name", ""))
        if name != path.stem:
            error(path, f"name '{name}' must match the file name '{path.stem}'")
        if not meta.get("description"):
            error(path, "missing description (it is how the coordinator decides to delegate)")
        tools = [t.split("(")[0] for t in frontmatter.as_list(meta.get("tools"))]
        if not tools:
            error(path, "no 'tools' list: the agent would inherit every tool; grant the minimum instead")
        for tool in tools:
            if tool not in KNOWN_TOOLS and not tool.startswith("mcp__"):
                warn(path, f"unknown tool '{tool}'")
        if name in READ_ONLY_AGENTS and WRITE_TOOLS & set(tools):
            error(path, "this agent's independence depends on being read-only; remove Edit/Write")
        if name in INSPECT_ONLY_AGENTS and "Bash" in tools and "readonly-bash.sh" not in str(meta.get("hooks", "")):
            error(path, "a reviewer with Bash must run .claude/hooks/readonly-bash.sh as a PreToolUse hook")
        for key in meta:
            if key not in AGENT_KEYS:
                warn(path, f"unknown front matter key '{key}'")
        for match in re.finditer(r"command:\s*(.+)", str(meta.get("hooks", ""))):
            check_script(path, match.group(1).strip().strip("'"))
        if len(body) > 30000:
            error(path, "body exceeds 30,000 characters, the limit for Copilot custom agents")
        if not body.strip():
            error(path, "agent has no system prompt")


def check_instruction_files() -> None:
    agents_md = ROOT / "AGENTS.md"
    claude_md = ROOT / "CLAUDE.md"
    copilot_md = ROOT / ".github" / "copilot-instructions.md"
    for path in (agents_md, claude_md, copilot_md):
        if not path.is_file():
            error(path, "missing")
            continue
        lines = path.read_text(encoding="utf-8").count("\n")
        limit = LINE_LIMITS[rel(path)]
        if lines > limit:
            error(path, f"{lines} lines; limit is {limit}. Move detail to docs/ and link to it")
    if claude_md.is_file():
        first = next((l.strip() for l in claude_md.read_text(encoding="utf-8").splitlines() if l.strip()), "")
        if first != "@AGENTS.md":
            error(claude_md, "first line must be '@AGENTS.md' so Claude Code loads the shared instructions")
    if copilot_md.is_file() and copilot_md.read_text(encoding="utf-8").startswith("---"):
        error(copilot_md, "must not have front matter")
    if not (ROOT / "REVIEW.md").is_file():
        error("REVIEW.md", "missing (shared review checklist)")


def check_scripts() -> None:
    patterns = [".claude/hooks/*.sh", ".claude/hooks/policy/*.sh", ".github/hooks/scripts/*.sh", "scripts/dev/*.sh", "scripts/dev/tasks/*.sh"]
    for pattern in patterns:
        for path in sorted(ROOT.glob(pattern)):
            if not os.access(path, os.X_OK):
                error(path, "not executable (chmod +x)")
            result = subprocess.run(["bash", "-n", str(path)], capture_output=True, text=True)
            if result.returncode != 0:
                error(path, f"shell syntax error: {result.stderr.strip()}")


def check_workflows() -> None:
    for path in sorted((ROOT / ".github" / "workflows").glob("*.y*ml")):
        text = path.read_text(encoding="utf-8")
        if not re.search(r"^permissions:", text, re.M):
            error(path, "no top-level 'permissions:' block; start from 'contents: read'")
        if "pull_request_target" in text:
            error(path, "uses pull_request_target, which runs with secrets against untrusted code")
        for match in re.finditer(r"^\s*-?\s*uses:\s*([^\s#]+)", text, re.M):
            ref = match.group(1)
            if ref.startswith("./") or ref.startswith("docker://"):
                continue
            if not re.search(r"@[0-9a-f]{40}$", ref):
                error(path, f"action '{ref}' is not pinned to a full commit SHA")
        # Text an outsider can choose: titles, bodies, branch names, commit messages.
        untrusted = re.compile(
            r"\$\{\{[^}]*github\.(head_ref|event\.(issue|pull_request|comment|review|discussion)\.(title|body)"
            r"|event\.pull_request\.head\.(ref|label)|event\.head_commit\.message|event\.commits"
            r"|event\.workflow_run\.head_(branch|commit))"
        )
        for number, line in enumerate(text.splitlines(), 1):
            if untrusted.search(line) and not re.match(r"^\s*[A-Z][A-Z0-9_]*:\s", line):
                error(path, f"line {number}: untrusted event text is interpolated outside an env assignment; pass it through 'env:' or let the agent fetch it by number")


def main() -> int:
    check_settings()
    check_mcp()
    check_copilot_hooks()
    check_rules()
    check_skills()
    check_agents()
    check_instruction_files()
    check_scripts()
    check_workflows()
    for message in warnings:
        print(f"warning: {message}")
    for message in errors:
        print(f"error: {message}")
    if errors:
        print(f"\nagent config: {len(errors)} error(s), {len(warnings)} warning(s)")
        return 1
    print(f"agent config valid ({len(warnings)} warning(s))")
    return 0


if __name__ == "__main__":
    sys.exit(main())
