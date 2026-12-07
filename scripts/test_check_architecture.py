#!/usr/bin/env python3
"""Fixture tests for check_architecture.py.

Each folder in tests/architecture/fixtures is a miniature repository. Its
expected.txt lists the rules that must fire; the `clean` fixture expects none,
which also proves that references inside comments and string literals are
ignored. Run by `python scripts/validate.py fast`.
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_architecture  # noqa: E402

FIXTURES = Path(__file__).resolve().parents[1] / "tests" / "architecture" / "fixtures"


def main() -> int:
    failures = 0
    cases = sorted(p for p in FIXTURES.iterdir() if p.is_dir())
    for case in cases:
        expected = {r.strip() for r in (case / "expected.txt").read_text().split() if r.strip()}
        fired = {f.rule for f in check_architecture.run(case)}
        if expected:
            ok = expected <= fired
        else:
            ok = not fired
        if not ok:
            failures += 1
            print(f"FAIL {case.name}: expected {sorted(expected) or 'none'}, fired {sorted(fired) or 'none'}")
            for f in check_architecture.run(case):
                print(f"     {f.rule}: {f.path}: {f.message}")
        else:
            print(f"ok   {case.name}: {sorted(expected) or 'no findings'}")
    print(f"Architecture fixtures: {'FAIL' if failures else 'PASS'} ({len(cases)} cases, {failures} failed)")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
