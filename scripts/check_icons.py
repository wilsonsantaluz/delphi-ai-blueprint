#!/usr/bin/env python3
"""Check literal Rhema icon names against names in its pinned release."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ICONS = set(json.loads((ROOT / "dependencies/rhema-icons-v0.1.0.json").read_text(encoding="utf-8"))["icons"])
ASSIGNMENT = re.compile(r"\b(?:IconName|TitleIcon)\s*(?::=|=)\s*'([^']+)'", re.I)

def check() -> list[str]:
    problems = []
    if len(ICONS) < 60 or len(ICONS) != len(set(ICONS)):
        problems.append("Pinned upstream icon inventory is missing or inconsistent")
    for directory in (ROOT / "src", ROOT / "templates"):
        for file in directory.rglob("*"):
            if file.suffix.lower() not in {".pas", ".dfm", ".txt"}:
                continue
            content = file.read_text(encoding="utf-8-sig", errors="replace")
            for match in ASSIGNMENT.finditer(content):
                if match.group(1) not in ICONS:
                    problems.append(f"{file.relative_to(ROOT)}: unknown Rhema icon '{match.group(1)}'")
    return problems

if __name__ == "__main__":
    errors = check()
    for error in errors:
        print("ERROR:", error, file=sys.stderr)
    print(f"Rhema VCL icon names: {'FAIL' if errors else 'PASS'} ({len(ICONS)} pinned names)")
    raise SystemExit(bool(errors))
