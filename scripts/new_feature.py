#!/usr/bin/env python3
"""Create a CRUD feature by copying the Customers reference slice.

The copy has the reference fields (name, e-mail, version) and is complete:
domain, application, infrastructure, API, desktop screen, migration, tests and
every registration point. Adapt the fields afterwards.

  python scripts/new_feature.py --name Supplier --plural Suppliers
  python scripts/new_feature.py --name Supplier --plural Suppliers --dry-run
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
import uuid
from pathlib import Path

RINGS = ("domain", "application", "infrastructure", "api", "desktop")
REFERENCE = "Customers"


class Feature:
    def __init__(self, name: str, plural: str):
        self.name, self.plural = name, plural
        self.route = plural.lower()
        words = {
            "Customers": plural, "Customer": name,
            "customers": plural.lower(), "customer": name.lower(),
            "CUSTOMERS": plural.upper(), "CUSTOMER": name.upper(),
        }
        self._words = words
        self._rx = re.compile("|".join(words))  # plural forms come first

    def rename(self, text: str) -> str:
        text = self._rx.sub(lambda m: self._words[m.group(0)], text)
        # Interface GUIDs must be unique across the program.
        return re.sub(r"\['\{[0-9A-Fa-f-]{36}\}'\]",
                      lambda _: "['{%s}']" % str(uuid.uuid4()).upper(), text)


def read(path: Path) -> tuple[str, str, bool]:
    raw = path.read_bytes()
    bom = "﻿" if raw.startswith(b"\xef\xbb\xbf") else ""
    return raw.decode("utf-8-sig").replace("\r\n", "\n"), bom, b"\r\n" in raw


def encode(text: str, bom: str = "", crlf: bool = True) -> bytes:
    if crlf:
        text = text.replace("\n", "\r\n")
    return (bom + text).encode("utf-8")


def insert(text: str, pattern: str, addition: str, where: str, before: bool = False) -> str:
    match = re.search(pattern, text, re.M)
    if not match:
        raise SystemExit(f"{where}: registration anchor not found: {pattern}")
    at = match.start() if before else match.end()
    return text[:at] + addition + text[at:]


def copied_units(root: Path, f: Feature) -> dict[Path, bytes]:
    out: dict[Path, bytes] = {}
    for ring in RINGS:
        source = root / "src" / ring / REFERENCE
        for path in sorted(source.glob("*")):
            if path.suffix not in (".pas", ".dfm"):
                continue
            text, bom, crlf = read(path)
            target = root / "src" / ring / f.plural / f.rename(path.name)
            out[target] = encode(f.rename(text), bom, crlf)
    return out


def permissions(root: Path, f: Feature) -> tuple[Path, bytes]:
    path = root / "src/domain/Identity/Blueprint.Domain.Identity.Permissions.pas"
    text, bom, crlf = read(path)
    codes = ", ".join(f"'{f.route}.{verb}'" for verb in ("read", "write", "delete"))
    text = insert(text, r"Result := \[\n", f"    {codes},\n", path.name)
    return path, encode(text, bom, crlf)


def desktop_modules(root: Path, f: Feature) -> tuple[Path, bytes]:
    path = root / "src/desktop/Blueprint.Desktop.Modules.pas"
    text, bom, crlf = read(path)
    text = insert(text, r"^  Blueprint\.Desktop\.Settings\.View,\n",
                  f"  Blueprint.Desktop.{f.plural}.Frame,\n", path.name, before=True)
    text = insert(text, r"^  AModules\.AddScreen\(TSettingsView\);\n",
                  f"  AModules.AddScreen(T{f.plural}Frame);\n", path.name, before=True)
    return path, encode(text, bom, crlf)


def shell(root: Path, f: Feature, icon: str, title: str) -> dict[Path, bytes]:
    pas = root / "src/desktop/Shell/Blueprint.Desktop.Shell.Main.pas"
    text, bom, crlf = read(pas)
    text = insert(text, r"^    MenuSettings: TBlueprintNavButton;\n",
                  f"    Menu{f.plural}: TBlueprintNavButton;\n", pas.name, before=True)
    out = {pas: encode(text, bom, crlf)}

    dfm = pas.with_suffix(".dfm")
    text, bom, crlf = read(dfm)
    block = re.search(r"^    object MenuSettings: TBlueprintNavButton\n.*?^    end\n",
                      text, re.M | re.S)
    if not block:
        raise SystemExit(f"{dfm.name}: MenuSettings button not found")
    top = int(re.search(r"Top = (\d+)", block[0])[1])
    order = int(re.search(r"TabOrder = (\d+)", block[0])[1])
    button = (block[0]
              .replace("MenuSettings", f"Menu{f.plural}")
              .replace("IconName = 'settings'", f"IconName = '{icon}'")
              .replace("Caption = 'Settings'", f"Caption = '{title}'")
              .replace("Route = 'settings'", f"Route = '{f.route}'"))

    def shift(match: re.Match) -> str:
        body = match[0]
        body = re.sub(r"Top = (\d+)", lambda m: f"Top = {int(m[1]) + 40}", body, count=1)
        return re.sub(r"TabOrder = (\d+)", lambda m: f"TabOrder = {int(m[1]) + 1}", body)

    # Settings and About move down one slot; the new button takes their place.
    head, tail = text[:block.start()], text[block.start():]
    tail, count = re.subn(r"^    object Menu(?:Settings|About): .*?^    end\n", shift,
                          tail, flags=re.M | re.S)
    if count != 2:
        raise SystemExit(f"{dfm.name}: expected the Settings and About buttons")
    label = re.search(r"object UserLabel: TLabel\n\s+Left = \d+\n\s+Top = (\d+)", head)
    if label and top + 80 + 36 > int(label[1]):
        print("WARNING: the sidebar is full; review the shell layout in the IDE.")

    out[dfm] = encode(head + button + tail, bom, crlf)
    return out


def migration(root: Path, f: Feature) -> tuple[Path, bytes]:
    folder = root / "database/migrations"
    number = max(int(p.name.split("_")[0]) for p in folder.glob("*.sql")) + 1
    table = f.plural.upper()
    grants = "".join(
        f"INSERT INTO ROLE_PERMISSIONS (ROLE_ID, PERMISSION_CODE)\n"
        f"  SELECT ID, '{f.route}.{verb}' FROM ROLE_DEFINITIONS WHERE CODE = 'administrator';\n"
        for verb in ("read", "write", "delete"))
    sql = f"""CREATE TABLE {table} (
  ID VARCHAR(36) NOT NULL PRIMARY KEY,
  NAME VARCHAR(120) NOT NULL,
  EMAIL VARCHAR(254),
  VERSION INTEGER DEFAULT 1 NOT NULL CHECK (VERSION >= 1),
  CREATED_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
  UPDATED_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
);
CREATE UNIQUE INDEX UX_{table}_EMAIL ON {table} COMPUTED BY (UPPER(EMAIL));
{grants}"""
    return folder / f"{number:03d}_{f.route}.sql", encode(sql, crlf=False)


CONTROLLER_TEST = """unit Blueprint.Customers.Controller.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TCustomersScreenControllerTests = class
  public
    [Test] procedure ValidateRequiresNameAndPlausibleEmail;
  end;

implementation

uses
  Blueprint.Desktop.Customers.Controller,
  Blueprint.Desktop.Customers.Gateway;

procedure TCustomersScreenControllerTests.ValidateRequiresNameAndPlausibleEmail;
var
  Controller: TCustomersController;
  Error: string;
begin
  // Validation never reaches the gateway; the HTTP one is created unconnected.
  Controller := TCustomersController.Create(TCustomersGateway.Create(nil));
  try
    Assert.IsFalse(Controller.Validate(' ', '', Error));
    Assert.IsFalse(Controller.Validate('Ada', 'not-an-address', Error));
    Assert.IsTrue(Controller.Validate('Ada', 'ada@example.org', Error));
  finally
    Controller.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TCustomersScreenControllerTests);
end.
"""


def tests(root: Path, f: Feature) -> dict[Path, bytes]:
    base = root / "tests/delphi"
    application, bom, crlf = read(base / "Blueprint.Application.Tests.pas")
    application = application.replace("unit Blueprint.Application.Tests;",
                                      "unit Blueprint.Customers.Application.Tests;")
    out = {}
    units = (("Blueprint.Tests", "Application", application, bom, crlf),
             ("Blueprint.Desktop.Tests", "Controller", CONTROLLER_TEST, "", True))
    for project, role, source, mark, newline in units:
        unit = f"Blueprint.{f.plural}.{role}.Tests"
        relative = f"{f.plural}\\{unit}.pas"
        out[base / f.plural / f"{unit}.pas"] = encode(f.rename(source), mark, newline)

        dpr = base / f"{project}.dpr"
        text, b, c = read(dpr)
        text = insert(text, r"^  Blueprint\.Tests\.LeakMonitor in ",
                      f"  {unit} in '{relative}',\n", dpr.name, before=True)
        out[dpr] = encode(text, b, c)

        dproj = base / f"{project}.dproj"
        text, b, c = read(dproj)
        text = insert(text, r"^[ \t]*<DCCReference ",
                      f'        <DCCReference Include="{relative}"/>\n', dproj.name, before=True)
        out[dproj] = encode(text, b, c)
    return out


def plan(root: Path, f: Feature, icon: str, title: str) -> dict[Path, bytes]:
    files = copied_units(root, f)
    for path, data in (permissions(root, f), desktop_modules(root, f), migration(root, f)):
        files[path] = data
    files.update(shell(root, f, icon, title))
    files.update(tests(root, f))
    return files


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--name", required=True, help="singular, PascalCase: Supplier")
    parser.add_argument("--plural", required=True, help="PascalCase: Suppliers")
    parser.add_argument("--title", help="menu caption (default: the plural)")
    parser.add_argument("--icon", default="list", help="Rhema VCL icon name")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    for value in (args.name, args.plural):
        if not re.fullmatch(r"[A-Z][A-Za-z0-9]{1,27}", value):
            parser.error(f"not a PascalCase identifier of 2..28 characters: {value}")
        if "customer" in value.lower():
            parser.error("the name must not contain the reference feature name")
    if args.name == args.plural:
        parser.error("--name and --plural must differ")
    title = args.title or args.plural
    if "'" in title or "'" in args.icon:
        parser.error("quotes are not allowed in --title or --icon")
    root = args.root.resolve()
    if any((root / "src" / ring / args.plural).exists() for ring in RINGS):
        parser.error(f"feature {args.plural} already exists")

    files = plan(root, Feature(args.name, args.plural), args.icon, title)
    for path in sorted(files):
        print(("update " if path.exists() else "create ") + path.relative_to(root).as_posix())
    if args.dry_run:
        print("DRY RUN: no files written.")
        return 0
    for path, data in files.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    subprocess.run([sys.executable, str(root / "scripts/sync_project_units.py")], check=True)
    print("Next: adapt the fields, then run scripts/build.ps1 -Target All and the tests.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
