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
    cmd(sys.executable, str(SCRIPTS / "test_check_architecture.py"))
    cmd(sys.executable, str(SCRIPTS / "check_architecture.py"), "--quiet")
    cmd(sys.executable, str(SCRIPTS / "check_dfm.py"))
    cmd(sys.executable, str(SCRIPTS / "sync_project_units.py"), "--check")
    cmd(sys.executable, str(SCRIPTS / "check_icons.py"))
    cmd(sys.executable, str(SCRIPTS / "new_feature.py"), "--name", "StaticExample", "--plural", "StaticExamples", "--dry-run")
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

def existing_artifact(env: str, default: Path) -> Path:
    raw = os.environ.get(env)
    path = Path(raw) if raw else default
    if not path.is_file():
        raise RuntimeError(
            f"NOT VERIFIED: missing compiled artifact {path}; build it first or set {env}."
        )
    return path

def integration() -> None:
    """Run the real Firebird/API/desktop integration runner on this host."""
    firebird_root = Path(
        os.environ.get("BLUEPRINT_FIREBIRD_ROOT")
        or ROOT / "build" / "firebird-5.0.4-x86"
    )
    if not (firebird_root / "isql.exe").is_file() or not (firebird_root / "fbclient.dll").is_file():
        raise RuntimeError(
            f"NOT VERIFIED: Firebird runtime missing at {firebird_root}; "
            "run scripts/prepare-deps.ps1 or set BLUEPRINT_FIREBIRD_ROOT."
        )
    api = existing_artifact("BLUEPRINT_API_EXE", ROOT / "build" / "Win32" / "bin" / "Blueprint.Api.Server.exe")
    desktop = existing_artifact("BLUEPRINT_DESKTOP_EXE", ROOT / "build" / "Win32" / "bin" / "Blueprint.Desktop.exe")
    runner = SCRIPTS / "integration.ps1"
    args = [
        "powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(runner),
        "-FirebirdRoot", str(firebird_root),
        "-ApiExe", str(api),
        "-DesktopExe", str(desktop),
    ]
    args.append("-SkipDesktop")
    try:
        cmd(*args)
    except subprocess.CalledProcessError as e:
        raise RuntimeError(
            f"Integration runner failed (exit {e.returncode}); see the PASS/FAIL lines above."
        ) from e
    print("FULL PASS: static checks, DUnitX, disposable Firebird, live API; desktop launch excluded (manual only).", flush=True)

def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("profile", choices=("fast", "regression", "full"), nargs="?", default="fast")
    args = p.parse_args()
    static()
    if args.profile in ("regression", "full"):
        run_tests()
    if args.profile == "full":
        integration()
    print(f"{args.profile.upper()} PASS", flush=True)
    return 0

if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as e:
        print(f"VALIDATION INCOMPLETE: {e}", file=sys.stderr)
        raise SystemExit(2)
