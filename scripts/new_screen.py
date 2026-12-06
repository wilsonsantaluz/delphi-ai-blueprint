#!/usr/bin/env python3
"""Create PAS/DFM text skeleton. Requires Delphi IDE validation before use."""
import argparse
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NAME = re.compile(r"^[A-Z][A-Za-z0-9]*$")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--name", required=True)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if not NAME.fullmatch(args.name):
        parser.error("Name must be PascalCase (Customers)")
    dest = ROOT / "src" / "generated" / args.name / "Desktop"
    substitutions = {
        "__NAME__": args.name,
        "__UNIT__": f"Blueprint.Desktop.{args.name}.Frame",
        "__CONTROLLER_UNIT__": f"Blueprint.Desktop.{args.name}.Controller",
    }
    sources = {
        dest / f"Blueprint.Desktop.{args.name}.Frame.pas": ROOT / "templates/screens/crud-list.pas.txt",
        dest / f"Blueprint.Desktop.{args.name}.Frame.dfm": ROOT / "templates/screens/crud-list.dfm.txt",
        dest / f"Blueprint.Desktop.{args.name}.Controller.pas": ROOT / "templates/screens/crud-controller.pas.txt",
    }
    for p in sources:
        if p.exists():
            parser.error(f"Would overwrite existing file: {p}")
    for path, template in sources.items():
        print(path.relative_to(ROOT))
        if args.dry_run:
            continue
        content = template.read_text(encoding="utf-8")
        for before, after in substitutions.items():
            content = content.replace(before, after)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8-sig", newline="\n")
    if args.dry_run:
        print("DRY RUN only")
    else:
        print("DFM/PAS scaffold created. Must be tested with Delphi 13 Designer.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
