#!/usr/bin/env python3
"""Cheap checks for new text-based VCL CRUD DFM archetypes, not visual tests."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
BANNED = re.compile(r"(?im)^\s*(?:object|inherited)\s+\w+\s*:\s*(?:TStringGrid|TDBGrid|TListView|TActionList|TPanel)\b")
ROOT_OBJECT = re.compile(r"(?m)^(?:object|inherited)\s+(\w+)\s*:\s*(\w+)")
NESTED_OBJECT = re.compile(r"(?m)^\s*(?:object|inherited)\s+\w+\s*:")
ROOT_TAB_ORDER = re.compile(r"(?im)^\s*TabOrder\s*=")
FORM_ONLY = re.compile(r"(?im)^\s*(ClientHeight|ClientWidth|TextHeight|OldCreateOrder|PixelsPerInch)\s*=")
REQUIRED = {
    "PageBody": "TRhemCard",
    "ListGrid": "TRhemDataGrid",
    "EditorCard": "TRhemCard",
    "ButtonSave": "TRhemButton",
    "ButtonCancel": "TRhemButton",
}

def check() -> list[str]:
    errors = []
    for path in sorted((ROOT / "src").rglob("*.dfm")):
        try:
            text = path.read_text(encoding="utf-8-sig")
        except UnicodeDecodeError:
            errors.append(f"{path.relative_to(ROOT)}: binary DFM cannot be checked here")
            continue
        match = BANNED.search(text)
        if match:
            errors.append(f"{path.relative_to(ROOT)}: unsupported legacy control {match.group(0).strip()}")
        # The root frame/form is not a child control: it has no TabOrder in
        # Delphi 13 (TFrame derives from TControl, not TWinControl). Only the
        # root property block is checked; child controls keep their TabOrder.
        root = ROOT_OBJECT.search(text)
        if root:
            block = text[root.end():]
            nested = NESTED_OBJECT.search(block)
            if nested:
                block = block[:nested.start()]
            if ROOT_TAB_ORDER.search(block):
                errors.append(
                    f"{path.relative_to(ROOT)}: root {root.group(2)} must not declare TabOrder"
                )
            # TFrame does not publish the form-only sizing properties: a frame
            # DFM that declares them raises EReadError when the screen opens.
            pas = path.with_suffix(".pas")
            if pas.exists() and re.search(
                    rf"(?i)\b{root.group(2)}\s*=\s*class\s*\(\s*T\w*Frame\s*\)",
                    pas.read_text(encoding="utf-8-sig")):
                bad = FORM_ONLY.findall(block)
                if bad:
                    errors.append(
                        f"{path.relative_to(ROOT)}: frame {root.group(2)} declares form-only "
                        f"properties {', '.join(sorted(set(bad)))}; use Width/Height")
        # Only claim mandatory CRUD structure for DFM explicitly designated as CRUD.
        if not path.name.endswith(".Frame.dfm"):
            continue
        for name, typ in REQUIRED.items():
            if not re.search(rf"(?im)^\s*object\s+{name}\s*:\s*{typ}\b", text):
                errors.append(f"{path.relative_to(ROOT)}: missing {name}: {typ}")
        if not re.search(r"(?is)object\s+EditorCard\s*:\s*TRhemCard\b[^\n]*\n(?:(?!\bobject\b).)*?Visible\s*=\s*False", text):
            errors.append(f"{path.relative_to(ROOT)}: embedded editor must start hidden")
    return errors

if __name__ == "__main__":
    results = check()
    for e in results:
        print("ERROR:", e, file=sys.stderr)
    print(f"DFM static checks: {'FAIL' if results else 'PASS'}")
    raise SystemExit(1 if results else 0)
