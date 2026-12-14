#!/usr/bin/env python3
"""Generate GitHub Copilot configuration from its Claude Code sources.

Sources of truth                 Generated mirrors
  .claude/rules/<name>.md    ->  .github/instructions/<name>.instructions.md
  .claude/agents/<name>.md   ->  .github/agents/<name>.agent.md
  .claude/skills/<name>/     ->  .github/skills/<name>/   (opt-in, see below)

Each convention is written once and both tools read their own format, so the
two can never disagree. Bodies are copied byte for byte; only the front matter
is translated. Generated files carry a "GENERATED from" marker, which the
path policy hook uses to refuse hand edits.

Skills are mirrored only when .github/skills/ already exists. Both tools read
.claude/skills/ on most surfaces, so the mirror is an opt-in for teams whose
Copilot surface does not (see docs/reference/tool-compatibility.md).

Usage:
  sync.py           write the generated files and remove stale ones
  sync.py --check   exit 1 if anything is out of date, changing nothing
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import frontmatter  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
RULES = ROOT / ".claude" / "rules"
AGENTS = ROOT / ".claude" / "agents"
SKILLS = ROOT / ".claude" / "skills"
OUT_INSTRUCTIONS = ROOT / ".github" / "instructions"
OUT_AGENTS = ROOT / ".github" / "agents"
OUT_SKILLS = ROOT / ".github" / "skills"

MARKER = "GENERATED from {source} - edit that file, then run: make sync-agent-config"

# Claude Code tool names to GitHub Copilot tool aliases.
TOOL_ALIASES = {
    "Read": "read",
    "Grep": "search",
    "Glob": "search",
    "Edit": "edit",
    "Write": "edit",
    "NotebookEdit": "edit",
    "Bash": "execute",
    "WebFetch": "web",
    "WebSearch": "web",
    "Agent": "agent",
    "TodoWrite": "todo",
}


def quote(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def copilot_glob(pattern: str) -> str:
    """Translate a Claude Code rule glob to a Copilot applyTo glob.

    Claude Code anchors a leading slash at the repository root and lets a bare
    pattern such as "*.md" match at any depth. Copilot globs are always
    relative to the root, so the slash is dropped and bare patterns gain "**/".
    """
    if pattern.startswith("/"):
        return pattern[1:]
    if "/" not in pattern:
        return "**/" + pattern
    return pattern


def render_instruction(source: Path) -> str:
    meta, body = frontmatter.read(source)
    paths = frontmatter.as_list((meta or {}).get("paths"))
    apply_to = ",".join(copilot_glob(p) for p in paths) if paths else "**"
    marker = MARKER.format(source=source.relative_to(ROOT).as_posix())
    return f"---\n# {marker}\napplyTo: {quote(apply_to)}\n---\n{body}"


def render_agent(source: Path) -> str:
    meta, body = frontmatter.read(source)
    meta = meta or {}
    tools: list[str] = []
    for tool in frontmatter.as_list(meta.get("tools")):
        alias = TOOL_ALIASES.get(tool.split("(")[0])
        if alias and alias not in tools:
            tools.append(alias)
    marker = MARKER.format(source=source.relative_to(ROOT).as_posix())
    lines = [
        "---",
        f"# {marker}",
        f"name: {meta.get('name', source.stem)}",
        f"description: {quote(str(meta.get('description', '')))}",
    ]
    if tools:
        lines.append("tools: [" + ", ".join(quote(t) for t in tools) + "]")
    lines.append("---")
    return "\n".join(lines) + "\n" + body


def desired_files() -> dict[Path, bytes]:
    wanted: dict[Path, bytes] = {}
    for source in sorted(RULES.glob("*.md")):
        target = OUT_INSTRUCTIONS / f"{source.stem}.instructions.md"
        wanted[target] = render_instruction(source).encode()
    for source in sorted(AGENTS.glob("*.md")):
        target = OUT_AGENTS / f"{source.stem}.agent.md"
        wanted[target] = render_agent(source).encode()
    if OUT_SKILLS.is_dir():
        for source in sorted(p for p in SKILLS.rglob("*") if p.is_file()):
            wanted[OUT_SKILLS / source.relative_to(SKILLS)] = source.read_bytes()
    return wanted


def existing_generated() -> set[Path]:
    found: set[Path] = set()
    found.update(OUT_INSTRUCTIONS.glob("*.instructions.md"))
    found.update(OUT_AGENTS.glob("*.agent.md"))
    if OUT_SKILLS.is_dir():
        found.update(p for p in OUT_SKILLS.rglob("*") if p.is_file())
    return found


def main() -> int:
    check = "--check" in sys.argv[1:]
    wanted = desired_files()
    stale = existing_generated() - set(wanted)
    changed = [p for p, data in wanted.items() if not p.exists() or p.read_bytes() != data]

    if check:
        for path in changed:
            print(f"out of date: {path.relative_to(ROOT)}")
        for path in sorted(stale):
            print(f"stale (source removed): {path.relative_to(ROOT)}")
        if changed or stale:
            print("Generated Copilot files differ from their sources. Run: make sync-agent-config")
            return 1
        print(f"agent config in sync ({len(wanted)} generated files)")
        return 0

    for path in changed:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(wanted[path])
        print(f"wrote {path.relative_to(ROOT)}")
    for path in sorted(stale):
        path.unlink()
        print(f"removed {path.relative_to(ROOT)}")
    if not changed and not stale:
        print(f"agent config already in sync ({len(wanted)} generated files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
