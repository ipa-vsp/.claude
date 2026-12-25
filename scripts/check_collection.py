#!/usr/bin/env python3
"""Check skills, agents and rules for broken links, names and size limits.

Usage: python3 scripts/check_collection.py      (standard library only)
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAX_LINES = 500
MAX_DESCRIPTION = 1024
NAME = re.compile(r"[a-z0-9]+(-[a-z0-9]+)*")
LINK = re.compile(r"\]\((?!https?:|mailto:|#)([^)\s]+)\)")
REFERENCE = re.compile(r"`((?:references|assets|scripts)/[\w./-]+\.\w+)`")


def frontmatter(text: str) -> dict[str, str]:
    """Return the top-level keys, joining folded lines. Not a full YAML parser."""
    match = re.match(r"---\n(.*?)\n---\n", text, re.DOTALL)
    if not match:
        return {}
    fields: dict[str, str] = {}
    key = ""
    for line in match[1].splitlines():
        if found := re.match(r"([\w-]+):\s*(.*)", line):
            key = found[1]
            fields[key] = found[2].strip().strip("\"'")
        elif key and line.startswith((" ", "\t")):
            fields[key] = f"{fields[key]} {line.strip()}".strip()
    return fields


def without_code(text: str) -> str:
    return re.sub(r"^(```|~~~).*?^\1", "", text, flags=re.DOTALL | re.MULTILINE)


def check_header(path: Path, expected: str, errors: list[str]) -> None:
    fields = frontmatter(path.read_text(encoding="utf-8"))
    where = path.relative_to(ROOT)
    name, description = fields.get("name", ""), fields.get("description", "")
    if name != expected or not NAME.fullmatch(name) or len(name) > 64:
        errors.append(f"{where}: name is {name!r}, expected {expected!r}")
    if not description:
        errors.append(f"{where}: no description")
    if len(description) > MAX_DESCRIPTION:
        errors.append(f"{where}: description has {len(description)} characters")


def main() -> int:
    errors: list[str] = []
    skills = sorted(p.parent for p in (ROOT / "skills").glob("*/SKILL.md"))
    agents = sorted((ROOT / "agents").glob("*.md"))

    for folder in (p for p in (ROOT / "skills").iterdir() if p.is_dir()):
        if folder not in skills:
            errors.append(f"skills/{folder.name}: no SKILL.md")

    for skill in skills:
        path = skill / "SKILL.md"
        check_header(path, skill.name, errors)
        lines = len(path.read_text(encoding="utf-8").splitlines())
        if lines > MAX_LINES:
            errors.append(f"skills/{skill.name}/SKILL.md: {lines} lines (max {MAX_LINES})")
        for name in REFERENCE.findall(without_code(path.read_text(encoding="utf-8"))):
            if not (skill / name).exists() and not (ROOT / name).exists():
                errors.append(f"skills/{skill.name}/SKILL.md: missing {name}")

    for agent in agents:
        check_header(agent, agent.stem, errors)

    # The orientation files must list everything, and nothing that is gone.
    for doc in (ROOT / "CLAUDE.md", ROOT / "README.md"):
        text = doc.read_text(encoding="utf-8")
        for name in [s.name for s in skills] + [a.stem for a in agents]:
            if f"`{name}`" not in text and f"/{name}" not in text:
                errors.append(f"{doc.name}: does not mention {name}")

    known = {s.name for s in skills} | {a.stem for a in agents} | {"rust-version"}  # a Cargo key
    own = [ROOT / "CLAUDE.md", ROOT / "README.md", *agents]
    own += [p for d in ("rules", "commands") for p in (ROOT / d).glob("*.md")]
    for path in own:
        for name in re.findall(r"`((?:uab|uat|ros2|rust|python|cpp)-[a-z-]+)`", path.read_text(encoding="utf-8")):
            if name not in known:
                errors.append(f"{path.relative_to(ROOT)}: unknown skill or agent {name}")

    markdown = own + [p for s in skills if s.name != "isaaclab" for p in s.rglob("*.md")]
    for path in markdown:
        for target in LINK.findall(without_code(path.read_text(encoding="utf-8"))):
            if not (path.parent / target.split("#")[0]).exists():
                errors.append(f"{path.relative_to(ROOT)}: broken link {target}")

    print("\n".join(errors) or "OK", f"\n{len(skills)} skills, {len(agents)} agents, {len(errors)} errors")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
