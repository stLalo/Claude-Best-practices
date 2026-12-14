"""Minimal front-matter reader shared by the agent-config scripts.

Agent configuration files use a small, regular subset of YAML: scalar values,
lists of scalars, and (for hooks) nested blocks that these scripts only need to
carry or search as text. Parsing that subset here keeps the scripts free of
third-party dependencies, so they run in any container that has Python 3.
"""

from __future__ import annotations

import re
from pathlib import Path

_KEY = re.compile(r"^([A-Za-z_][A-Za-z0-9_-]*):\s*(.*)$")


def _unquote(value: str) -> str:
    value = value.strip()
    if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
        return value[1:-1]
    return value


def split(text: str) -> tuple[str | None, str]:
    """Return (front matter, body). Front matter is None when absent."""
    if not text.startswith("---\n"):
        return None, text
    end = text.find("\n---\n", 4)
    if end == -1:
        if text.rstrip().endswith("\n---"):
            return text[4 : text.rstrip().rfind("\n---") + 1], ""
        return None, text
    return text[4 : end + 1], text[end + 5 :]


def parse(front: str) -> dict[str, object]:
    """Parse top-level keys. Values are str, list[str], or raw block text."""
    data: dict[str, object] = {}
    key: str | None = None
    block: list[str] = []

    def flush() -> None:
        if key is None:
            return
        items = [line.strip() for line in block if line.strip()]
        if items and all(item.startswith("- ") for item in items):
            data[key] = [_unquote(item[2:]) for item in items]
        else:
            data[key] = "\n".join(block)

    for line in front.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        match = _KEY.match(line)
        if match:
            flush()
            key, block = None, []
            name, value = match.group(1), match.group(2).strip()
            if value in ("", "|", ">", "|-", ">-"):
                key = name
            elif value.startswith("[") and value.endswith("]"):
                data[name] = [_unquote(v) for v in value[1:-1].split(",") if v.strip()]
            else:
                data[name] = _unquote(value)
        elif key is not None:
            block.append(line)
    flush()
    return data


def read(path: Path) -> tuple[dict[str, object] | None, str]:
    """Return (parsed front matter or None, body) for a Markdown file."""
    front, body = split(path.read_text(encoding="utf-8"))
    return (None if front is None else parse(front)), body


def as_list(value: object) -> list[str]:
    """Normalise a scalar-or-list field ("a, b" or ["a", "b"]) to a list."""
    if value is None:
        return []
    if isinstance(value, list):
        return [str(v).strip() for v in value if str(v).strip()]
    return [part.strip() for part in re.split(r",(?![^()]*\))", str(value)) if part.strip()]
