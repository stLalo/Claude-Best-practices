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

Only generated files are ever replaced or removed. A hand-written file in an
output directory is left alone, and one that sits where a generated file
belongs stops the run. Symbolic links in an output path stop it too, so the
generator cannot be steered into writing or deleting outside .github/.

Skills are mirrored only when .github/skills/ already exists. Both tools read
.claude/skills/ on most surfaces, so the mirror is an opt-in for teams whose
Copilot surface does not (see docs/reference/tool-compatibility.md).

Usage:
  sync.py           write the generated files and remove stale ones
  sync.py --check   exit 1 if anything is out of date, changing nothing

Mirrored skills carry no marker (they are byte copies), so the files this
script wrote are listed in .github/skills/.generated-files.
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
MARKER_PREFIX = "GENERATED from "
MANIFEST = OUT_SKILLS / ".generated-files"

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
    """A double-quoted YAML scalar on one line, whatever the value holds."""
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    escaped = escaped.replace("\r", "").replace("\n", "\\n")
    return '"' + escaped + '"'


def fail(message: str) -> None:
    print(f"error: {message}", file=sys.stderr)
    raise SystemExit(1)


def require_plain_path(path: Path) -> None:
    """Stop if anything from the repository root down to path is a symlink."""
    current = path
    while current != ROOT and current != current.parent:
        if current.is_symlink():
            fail(
                f"{current.relative_to(ROOT)} is a symbolic link. Generated files are "
                "written and removed only in real directories under .github/; remove the link."
            )
        current = current.parent
    if not path.resolve().is_relative_to((ROOT / ".github").resolve()):
        fail(f"{path} is outside .github/")


def is_marked(path: Path) -> bool:
    try:
        with path.open(encoding="utf-8", errors="replace") as handle:
            head = handle.read(600)
    except OSError:
        return False
    return MARKER_PREFIX in head


def manifest_entries() -> set[Path]:
    if not MANIFEST.is_file():
        return set()
    entries: set[Path] = set()
    for line in MANIFEST.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or line.startswith("/") or ".." in Path(line).parts:
            continue
        entries.add(OUT_SKILLS / line)
    return entries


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
        f"name: {quote(str(meta.get('name', source.stem)))}",
        f"description: {quote(str(meta.get('description', '')))}",
    ]
    if tools:
        lines.append("tools: [" + ", ".join(quote(t) for t in tools) + "]")
    lines.append("---")
    return "\n".join(lines) + "\n" + body


def desired_files() -> dict[Path, bytes]:
    wanted: dict[Path, bytes] = {}
    for source in sorted(p for p in RULES.glob("*.md") if not p.is_symlink()):
        target = OUT_INSTRUCTIONS / f"{source.stem}.instructions.md"
        wanted[target] = render_instruction(source).encode()
    for source in sorted(p for p in AGENTS.glob("*.md") if not p.is_symlink()):
        target = OUT_AGENTS / f"{source.stem}.agent.md"
        wanted[target] = render_agent(source).encode()
    if OUT_SKILLS.is_dir():
        mirrored: list[str] = []
        for source in sorted(p for p in SKILLS.rglob("*") if p.is_file() and not p.is_symlink()):
            relative = source.relative_to(SKILLS)
            wanted[OUT_SKILLS / relative] = source.read_bytes()
            mirrored.append(relative.as_posix())
        header = "# Files copied from .claude/skills/ by scripts/agent-config/sync.py. Do not edit.\n"
        wanted[MANIFEST] = (header + "".join(f"{name}\n" for name in mirrored)).encode()
    return wanted


def existing_generated() -> set[Path]:
    """Files this script wrote earlier: marked, or listed in the skills manifest."""
    found: set[Path] = set()
    found.update(p for p in OUT_INSTRUCTIONS.glob("*.instructions.md") if is_marked(p))
    found.update(p for p in OUT_AGENTS.glob("*.agent.md") if is_marked(p))
    found.update(p for p in manifest_entries() if p.is_file())
    return found


def hand_written_in_the_way(wanted: dict[Path, bytes]) -> list[Path]:
    """Existing files at a generated path that this script did not write."""
    listed = manifest_entries()
    blocked: list[Path] = []
    for path, data in wanted.items():
        if path == MANIFEST or not path.exists():
            continue
        if OUT_SKILLS in path.parents:
            ours = path in listed or path.read_bytes() == data
        else:
            ours = is_marked(path)
        if not ours:
            blocked.append(path)
    return blocked


def main() -> int:
    check = "--check" in sys.argv[1:]
    for directory in (OUT_INSTRUCTIONS, OUT_AGENTS, OUT_SKILLS):
        require_plain_path(directory)
    wanted = desired_files()
    for path in wanted:
        require_plain_path(path)
    blocked = hand_written_in_the_way(wanted)
    if blocked:
        for path in sorted(blocked):
            print(f"hand-written file where a generated one belongs: {path.relative_to(ROOT)}")
        print(
            "Move its content into the matching source under .claude/ (or rename the "
            "file), then run: make sync-agent-config"
        )
        return 1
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
