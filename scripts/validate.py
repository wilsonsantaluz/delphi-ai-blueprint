#!/usr/bin/env python3
"""Proportional validation with honest missing-host behavior."""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import re
import subprocess
import sys
import json

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "scripts"

def cmd(*args: str) -> None:
    subprocess.run(args, cwd=ROOT, check=True)

def static() -> None:
    for fname in ("AGENTS.md", "CLAUDE.md", "LICENSE", "README.md"):
        if not (ROOT / fname).is_file():
            raise RuntimeError(f"Missing {fname}")
    if "MIT License" not in (ROOT / "LICENSE").read_text(encoding="utf-8"):
        raise RuntimeError("Unexpected license")
    for path in (ROOT / "src").rglob("*.pas"):
        data = path.read_text(encoding="utf-8-sig")
        if not re.search(r"(?im)^\s*unit\s+Blueprint\.", data):
            raise RuntimeError(f"Unexpected namespace: {path}")
    for path in (ROOT / "src").rglob("*.dfm"):
        if not path.read_bytes().startswith(b"object") and not path.read_bytes().startswith(b"\xef\xbb\xbfobject") :
            raise RuntimeError(f"Unexpected DFM header: {path}")
    for path in (ROOT / "src").rglob("*"):
        if path.name in {"RhemaVCL.Icons.res", "RhemaVCL.Palette.dcr"}:
            raise RuntimeError(f"Rhema assets must remain external: {path}")
    cmd(sys.executable, str(SCRIPTS / "check_architecture.py"))
    cmd(sys.executable, str(SCRIPTS / "check_dfm.py"))
    cmd(sys.executable, str(SCRIPTS / "check_icons.py"))
    cmd(sys.executable, str(SCRIPTS / "new_module.py"), "--name", "StaticExample", "--route", "static-example", "--dry-run")
    print("FAST PASS: source, boundaries and generator; no compiler invoked.", flush=True)

def require(name: str, env: str) -> Path:
    raw = os.environ.get(env)
    if not raw or not Path(raw).is_file():
        raise RuntimeError(f"NOT VERIFIED: {name}; set {env} to an existing validated artifact.")
    return Path(raw)

def run_tests() -> None:
    executable = require("DUnitX executable", "BLUEPRINT_TEST_EXE")
    cmd(str(executable))
    print("DUnitX executable finished successfully.", flush=True)

def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("profile", choices=("fast", "regression", "full"), nargs="?", default="fast")
    args = p.parse_args()
    static()
    if args.profile in ("regression", "full"):
        run_tests()
    if args.profile == "full":
        require("API executable", "BLUEPRINT_API_EXE")
        require("Desktop executable", "BLUEPRINT_DESKTOP_EXE")
        require("Firebird integration evidence", "BLUEPRINT_DB_EVIDENCE")
        raise RuntimeError("Full integration still requires real API/desktop/database execution and review; artifact presence alone is not verification.")
    print(f"{args.profile.upper()} PASS", flush=True)
    return 0

if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as e:
        print(f"VALIDATION INCOMPLETE: {e}", file=sys.stderr)
        raise SystemExit(2)
