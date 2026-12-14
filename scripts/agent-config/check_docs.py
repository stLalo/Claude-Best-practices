#!/usr/bin/env python3
"""Check that the knowledge base is navigable and its references are real.

Agents act on what the documentation says and only find pages that something
links to, so three properties are enforced:

1. Every relative Markdown link resolves to a file in the repository.
2. Every page under docs/ is reachable from an entry point (AGENTS.md,
   README.md or docs/index.md) by following links. An orphan page is invisible
   to an agent navigating from the map.
3. Every repository path written in backticks in docs or agent configuration
   exists, so a renamed file cannot leave stale pointers behind.

Exit status is 1 when any check fails.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

ENTRY_POINTS = ["AGENTS.md", "README.md", "docs/index.md"]
SCAN_GLOBS = [
    "*.md",
    "docs/**/*.md",
    ".claude/rules/*.md",
    ".claude/agents/*.md",
    ".claude/skills/**/*.md",
    ".github/*.md",
    ".github/ISSUE_TEMPLATE/*.md",
]

# Backticked paths are checked when they start with one of these.
PATH_PREFIXES = (".claude/", ".github/", "docs/", "scripts/")
ROOT_FILES = {"AGENTS.md", "CLAUDE.md", "REVIEW.md", "README.md", "SECURITY.md", "CONTRIBUTING.md", "Makefile", ".mcp.json", "LICENSE", ".gitignore", ".editorconfig", ".env.example"}

# Paths that are created at runtime, belong to the adopting repository, or
# name an opt-in location. They are documented but need not exist here.
OPTIONAL_PREFIXES = (
    ".claude/scratch/",
    ".claude/settings.local.json",
    ".claude/worktrees/",
    ".claude/CLAUDE.md",
    ".claude/commands/",
    ".claude/approvals.yml",
    ".github/skills/",
    ".github/prompts/",
    "scripts/dev/tasks/",
    "docs/generated/",
)

LINK = re.compile(r"(?<!\!)\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
CODE_SPAN = re.compile(r"`([^`\n]+)`")
FENCE = re.compile(r"^(```|~~~)")
PLACEHOLDER = re.compile(r"[<>*{}$|\\\u2026]|YYYY|NNNN|\.\.\.|\bslug\b|\bname\b|\bNAME\b|\s")


def strip_fences(text: str) -> str:
    """Drop fenced code blocks: their contents are examples, not references."""
    kept: list[str] = []
    inside = False
    for line in text.splitlines():
        if FENCE.match(line.strip()):
            inside = not inside
            continue
        if not inside:
            kept.append(line)
    return "\n".join(kept)


def files_to_scan() -> list[Path]:
    found: set[Path] = set()
    for pattern in SCAN_GLOBS:
        found.update(p for p in ROOT.glob(pattern) if p.is_file())
    return sorted(found)


def main() -> int:
    errors: list[str] = []
    graph: dict[Path, set[Path]] = {}

    for path in files_to_scan():
        rel = path.relative_to(ROOT).as_posix()
        text = strip_fences(path.read_text(encoding="utf-8"))
        graph[path] = set()

        for match in LINK.finditer(CODE_SPAN.sub("", text)):
            target = match.group(1)
            if re.match(r"^[a-z][a-z0-9+.-]*:", target) or target.startswith("#"):
                continue
            target = target.split("#", 1)[0].split("?", 1)[0]
            if not target:
                continue
            resolved = (ROOT / target[1:]) if target.startswith("/") else (path.parent / target)
            resolved = resolved.resolve()
            if not resolved.exists():
                errors.append(f"{rel}: broken link -> {match.group(1)}")
            elif resolved.is_file():
                graph[path].add(resolved)
            elif (resolved / "README.md").is_file():
                graph[path].add(resolved / "README.md")
            elif (resolved / "index.md").is_file():
                graph[path].add(resolved / "index.md")

        for match in CODE_SPAN.finditer(text):
            token = match.group(1).strip().rstrip(".,;:")
            token = re.sub(r":\d+(-\d+)?$", "", token)
            if not (token.startswith(PATH_PREFIXES) or token in ROOT_FILES):
                continue
            if PLACEHOLDER.search(token) or token.startswith(OPTIONAL_PREFIXES):
                continue
            if not (ROOT / token).exists():
                errors.append(f"{rel}: references a path that does not exist -> `{token}`")

    reachable: set[Path] = set()
    queue = [ROOT / entry for entry in ENTRY_POINTS if (ROOT / entry).is_file()]
    for entry in ENTRY_POINTS:
        if not (ROOT / entry).is_file():
            errors.append(f"{entry}: entry point is missing")
    while queue:
        current = queue.pop()
        if current in reachable:
            continue
        reachable.add(current)
        queue.extend(graph.get(current, ()))

    for path in sorted((ROOT / "docs").rglob("*.md")):
        if path not in reachable:
            errors.append(f"{path.relative_to(ROOT).as_posix()}: orphan page; link it from docs/index.md or a page reachable from it")

    for message in errors:
        print(f"error: {message}")
    if errors:
        print(f"\ndocs check: {len(errors)} problem(s)")
        return 1
    print(f"docs check passed ({len(graph)} files, {len(reachable)} reachable from the entry points)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
