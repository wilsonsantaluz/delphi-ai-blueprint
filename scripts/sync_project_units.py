#!/usr/bin/env python3
r"""Keep .dpr uses clauses and .dproj DCCReference lists in sync with the
feature folders.

Each project declares the source roots it compiles. Every .pas file under a
root is listed in the .dpr (``Unit in 'path'``) and in the .dproj
(``<DCCReference Include="path"/>``); entries that point under a root but no
longer exist are removed. Entries outside the roots (test units, libraries,
forms) are left untouched, as are any child elements (<Form>, <FormType>) of
existing DCCReference items.

  python scripts/sync_project_units.py          # rewrite projects in place
  python scripts/sync_project_units.py --check  # exit 1 if any project drifts
"""
from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path, PureWindowsPath

REPO = Path(__file__).resolve().parent.parent

# project (without extension, relative to the repository) -> compiled roots
PROJECTS: dict[str, list[str]] = {
    'tests/delphi/Blueprint.Tests': ['src/domain', 'src/application'],
    'tests/delphi/Blueprint.Persistence.Tests': ['src/domain', 'src/infrastructure'],
    'tests/delphi/Blueprint.Api.Tests': ['src/domain', 'src/application', 'src/infrastructure', 'src/api'],
    'src/api/Blueprint.Api.Server': ['src/domain', 'src/application', 'src/infrastructure', 'src/api'],
    'src/desktop/Blueprint.Desktop': ['src/desktop'],
    'tests/delphi/Blueprint.Desktop.Tests': ['src/desktop'],
}

DFM_ROOT_RE = re.compile(r'^\s*(?:object|inherited)\s+(\w+)\s*:', re.M)


def form_name(unit: Path) -> str | None:
    """Root component name of the unit's DFM, or None without a DFM."""
    dfm = unit.with_suffix('.dfm')
    if not dfm.exists():
        return None
    match = DFM_ROOT_RE.search(dfm.read_text(encoding='utf-8-sig', errors='replace'))
    return match.group(1) if match else None

USES_RE = re.compile(r'(?is)(\buses\b)(.*?)(;)')
REF_RE = re.compile(
    r'(?P<indent>[ \t]*)<DCCReference\s+Include="(?P<path>[^"]+)"\s*'
    r'(?:/>|>.*?</DCCReference>)[ \t]*\r?\n', re.S)


def win_rel(target: Path, base: Path) -> str:
    return str(PureWindowsPath(os.path.relpath(target, base)))


def resolve(base: Path, win_path: str) -> Path:
    return (base / Path(win_path.replace('\\', '/'))).resolve()


def under(path: Path, roots: list[Path]) -> bool:
    return any(path == r or r in path.parents for r in roots)


def source_units(roots: list[Path], exclude: Path) -> list[Path]:
    files: list[Path] = []
    for root in roots:
        files.extend(sorted(p for p in root.rglob('*.pas') if p.resolve() != exclude))
    return files


def sync_dpr(dpr: Path, roots: list[Path]) -> tuple[str, list[str]]:
    text = dpr.read_text(encoding='utf-8-sig')
    match = USES_RE.search(text)
    if not match:
        raise SystemExit(f'{dpr}: no uses clause')
    base = dpr.parent
    entries = [e.strip() for e in match.group(2).split(',') if e.strip()]
    units = source_units(roots, dpr.with_suffix('.pas').resolve())
    unit_names = {u.stem.lower() for u in units}
    kept: list[str] = []
    existing: dict[str, str] = {}
    insert_at = None
    for entry in entries:
        m = re.match(r"([\w.]+)\s+in\s+'([^']+)'", entry)
        bare = re.fullmatch(r'([\w.]+)', entry)
        if (m and under(resolve(base, m.group(2)), roots)) or (
                bare and bare.group(1).lower() in unit_names):
            # A bare name resolved through the search path becomes explicit.
            if insert_at is None:
                insert_at = len(kept)
            if m:
                existing[resolve(base, m.group(2))] = entry
            continue
        kept.append(entry)
    managed = []
    for unit in units:
        # Reuse an entry (keeping its {Form} comment) only while its path is current.
        entry = existing.get(unit.resolve())
        if entry is None:
            entry = f"{unit.stem} in '{win_rel(unit, base)}'"
            form = form_name(unit)
            if form:
                entry += ' {' + form + '}'
        managed.append(entry)
    if insert_at is None:
        insert_at = sum(1 for e in kept if ' in ' not in e)
    final = kept[:insert_at] + managed + kept[insert_at:]
    clause = match.group(1) + '\n' + ',\n'.join('  ' + e for e in final) + match.group(3)
    new_text = text[:match.start()] + clause + text[match.end():]
    paths = []
    for e in final:
        m = re.match(r"[\w.]+\s+in\s+'([^']+)'", e)
        if m:
            paths.append(m.group(1))
    return new_text, paths


def sync_dproj(dproj: Path, paths: list[str]) -> str:
    text = dproj.read_text(encoding='utf-8-sig')
    refs = list(REF_RE.finditer(text))
    if not refs:
        raise SystemExit(f'{dproj}: no DCCReference items to anchor the list')
    indent = refs[0].group('indent')
    base = dproj.parent
    existing = {resolve(base, m.group('path')): m.group(0) for m in refs}

    def reference(path: str) -> str:
        unit = resolve(base, path)
        form = form_name(unit)
        old = existing.get(unit)
        if old is not None and (form is None or '<Form>' in old):
            return old
        if form is None:
            return f'{indent}<DCCReference Include="{path}"/>\n'
        return (f'{indent}<DCCReference Include="{path}">\n'
                f'{indent}    <Form>{form}</Form>\n'
                f'{indent}    <FormType>dfm</FormType>\n'
                f'{indent}</DCCReference>\n')

    block = ''.join(reference(p) for p in paths)
    first = refs[0].start()
    stripped = REF_RE.sub('', text)
    # Position of the first reference in the stripped text is unchanged.
    return stripped[:first] + block + stripped[first:]


def write_if_changed(path: Path, new_text: str, check: bool) -> bool:
    raw = path.read_bytes()
    crlf = b'\r\n' in raw
    bom = raw.startswith(b'\xef\xbb\xbf')
    body = new_text.replace('\r\n', '\n')
    if crlf:
        body = body.replace('\n', '\r\n')
    data = (b'\xef\xbb\xbf' if bom else b'') + body.encode('utf-8')
    if data == raw:
        return False
    if not check:
        path.write_bytes(data)
    return True


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    drift = []
    for project, root_names in PROJECTS.items():
        roots = [(REPO / r).resolve() for r in root_names]
        dpr = REPO / (project + '.dpr')
        dproj = REPO / (project + '.dproj')
        dpr_text, paths = sync_dpr(dpr, roots)
        if write_if_changed(dpr, dpr_text, args.check):
            drift.append(dpr)
        if write_if_changed(dproj, sync_dproj(dproj, paths), args.check):
            drift.append(dproj)
    for path in drift:
        print(('drift: ' if args.check else 'updated: ') + str(path.relative_to(REPO)))
    return 1 if (args.check and drift) else 0


if __name__ == '__main__':
    sys.exit(main())
