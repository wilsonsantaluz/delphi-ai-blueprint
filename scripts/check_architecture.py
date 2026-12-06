#!/usr/bin/env python3
"""Text-level architectural boundaries, intentionally independent of Delphi."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
RULES = {
    "domain": re.compile(r"\b(?:FireDAC|Horse|Dext|RhemaVCL|Vcl\.|Winapi\.|Trysil\.|Data\.DB)\b", re.I),
    "application": re.compile(r"\b(?:FireDAC|Horse|Dext|RhemaVCL|Vcl\.|Winapi\.|Trysil\.|Data\.DB)\b", re.I),
    "desktop": re.compile(r"\b(?:Dext\.|Horse|FireDAC|Trysil\.|TFDConnection|TFDQuery|FBConnection|TSQLQuery)\b", re.I),
    "api": re.compile(r"\b(?:FireDAC|Horse|Trysil\.|TFDConnection|TFDQuery|Vcl\.)\b", re.I),
}
# Aggregate units that used to own several screens, controllers or business
# operations. Each module now exposes one unit per operation/screen.
AGGREGATE_UNITS = {
    "blueprint.desktop.screens",
    "blueprint.desktop.controllers",
    "blueprint.application.administration",
    "blueprint.application.customers",
}
# Remove single-line Pascal comments; this is a fast lint, not a compiler/parser.
COMMENTS = re.compile(r"(?m)//[^\n]*")
FQ_UNIT = re.compile(r"(?im)^\s*unit\s+([\w.]+)\s*;")

def check() -> list[str]:
    errors = []
    for path in sorted((ROOT / "src").rglob("*.pas")):
        parts = {part.lower() for part in path.relative_to(ROOT / "src").parts}
        layer = next((x for x in RULES if x in parts), None)
        if not layer:
            continue
        text = path.read_text(encoding="utf-8-sig")
        stripped = COMMENTS.sub("", text)
        unit_match = FQ_UNIT.search(stripped)
        if not unit_match:
            errors.append(f"{path.relative_to(ROOT)}: missing unit declaration")
        elif unit_match.group(1).lower() in AGGREGATE_UNITS:
            errors.append(
                f"{path.relative_to(ROOT)}: aggregate unit "
                f"{unit_match.group(1)} is forbidden; use per-operation units")
        match = RULES[layer].search(stripped)
        if match:
            errors.append(f"{path.relative_to(ROOT)}: {layer} must not depend on {match.group(0)}")
    return errors

if __name__ == "__main__":
    results = check()
    for e in results:
        print("ERROR:", e, file=sys.stderr)
    print(f"Architecture: {'FAIL' if results else 'PASS'}")
    raise SystemExit(1 if results else 0)
