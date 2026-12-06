#!/usr/bin/env python3
"""Deterministic, dependency-free module skeleton. No Delphi IDE mutation."""
from __future__ import annotations

import argparse
import re
from pathlib import Path
from uuid import uuid5, NAMESPACE_URL

ROOT = Path(__file__).resolve().parents[1]
NAME = re.compile(r"^[A-Z][A-Za-z0-9]*$")
ROUTE = re.compile(r"^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$")


def render(name: str, route: str) -> dict[str, str]:
    singular = name[:-1] if name.endswith("s") else name
    guid = str(uuid5(NAMESPACE_URL, 'delphi-ai-blueprint/' + name)).upper()
    entity = f"""unit Blueprint.Domain.Entities.{singular};

interface

uses System.SysUtils;

type
  T{singular} = class
  private
    FId: string;
    FName: string;
  public
    constructor Create(const AId, AName: string);
    property Id: string read FId;
    property Name: string read FName;
  end;

implementation

constructor T{singular}.Create(const AId, AName: string);
begin
  inherited Create;
  if Trim(AId) = '' then
    raise EArgumentException.Create('ID required');
  if Trim(AName) = '' then
    raise EArgumentException.Create('Name required');
  FId := AId;
  FName := Trim(AName);
end;

end.
"""
    port = f"""unit Blueprint.Domain.Interfaces.{singular}Repository;

interface

uses Blueprint.Domain.Entities.{singular}, Blueprint.Domain.Management;

type
  // FindById transfers ownership of the entity to its caller.
  I{singular}Repository = interface
    ['{{{guid}}}']
    function FindById(const AId: string): T{singular};
    procedure Add(const AEntity: T{singular});
    function List(const Q: TPageQuery; out Total: Integer): TArray<T{singular}>;
  end;

implementation

end.
"""
    types = f"""unit Blueprint.Application.{name}.Types;

// Typed, transport-neutral inputs and results for the {name} use cases.

interface

uses Blueprint.Domain.Entities.{singular};

type
  T{singular}Result = record
    Id: string;
    Name: string;
    class function FromEntity(const AEntity: T{singular}): T{singular}Result; static;
  end;

  TCreate{singular}Input = record
    Name: string;
  end;

  T{name}ListResult = record
    Items: TArray<T{singular}Result>;
    Total: Integer;
  end;

implementation

class function T{singular}Result.FromEntity(
  const AEntity: T{singular}): T{singular}Result;
begin
  Result.Id := AEntity.Id;
  Result.Name := AEntity.Name;
end;

end.
"""
    create = f"""unit Blueprint.Application.{name}.Create{singular};

// Use case: create one {singular}. Authorization and the transaction boundary
// live here; the repository never commits.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Entities.{singular},
  Blueprint.Domain.Interfaces.{singular}Repository,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.{name}.Types;

type
  TCreate{singular} = class
  private
    FRepository: I{singular}Repository;
    FUnitOfWork: IUnitOfWork;
    FIds: IIdGenerator;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const ARepository: I{singular}Repository;
      const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
      const APolicy: IIdentityPolicy);
    function Execute(const AInput: TCreate{singular}Input): T{singular}Result;
  end;

implementation

uses System.SysUtils;

constructor TCreate{singular}.Create(const ARepository: I{singular}Repository;
  const AUnitOfWork: IUnitOfWork; const AIds: IIdGenerator;
  const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (ARepository = nil) or (AUnitOfWork = nil) or (AIds = nil) or
     (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRepository := ARepository;
  FUnitOfWork := AUnitOfWork;
  FIds := AIds;
  FPolicy := APolicy;
end;

function TCreate{singular}.Execute(
  const AInput: TCreate{singular}Input): T{singular}Result;
var
  Entity: T{singular};
begin
  FPolicy.Require('{route}.write');
  Entity := T{singular}.Create(FIds.NewId, AInput.Name);
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      // TODO: domain invariants and audit integration.
      FRepository.Add(Entity);
    end);
  Result := T{singular}Result.FromEntity(Entity);
end;

end.
"""
    listing = f"""unit Blueprint.Application.{name}.List{name};

// Use case: page {name}. Requires {route}.read.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Domain.Entities.{singular},
  Blueprint.Domain.Interfaces.{singular}Repository,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.{name}.Types;

type
  TList{name} = class
  private
    FRepository: I{singular}Repository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const ARepository: I{singular}Repository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AQuery: TPageQuery): T{name}ListResult;
  end;

implementation

uses System.SysUtils;

constructor TList{name}.Create(const ARepository: I{singular}Repository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (ARepository = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FRepository := ARepository;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TList{name}.Execute(const AQuery: TPageQuery): T{name}ListResult;
var
  Items: TArray<T{singular}>;
  Total, I: Integer;
begin
  FPolicy.Require('{route}.read');
  AQuery.Validate;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      Items := FRepository.List(AQuery, Total);
    end);
  SetLength(Result.Items, Length(Items));
  for I := 0 to High(Items) do
  begin
    Result.Items[I] := T{singular}Result.FromEntity(Items[I]);
    Items[I].Free;
  end;
  Result.Total := Total;
end;

end.
"""
    controller = f"""unit Blueprint.Desktop.{name}.Controller;

interface

type
  // Screen state and API adapter to be injected; no direct database access.
  T{name}ScreenController = class
  public
    procedure CancelEdit;
  end;

implementation

procedure T{name}ScreenController.CancelEdit;
begin
  // TODO: notify the view to restore its list and hide the editor.
end;

end.
"""
    doc = f"""# Generated module: {name}

Proposed REST route: `/v1/{route}`

## Completion checklist

- [ ] Domain invariants and value objects
- [ ] Repository contract + Trysil adapter with scoped FireDAC transaction
- [ ] Authorized application use cases and audit integration
- [ ] Dext attribute controller, request/response binding, If-Match/ETag and error mapping
- [ ] Rhema VCL browse-first grid, embedded editor, visual icon names verified
- [ ] Migration and seed of fictional data only
- [ ] DUnitX and API integration tests
- [ ] Delphi 13 IDE build, DFM serialization and real runtime validation

This skeleton is generated, not an implementation claiming end-to-end behavior.
"""
    return {
        f"Domain/Blueprint.Domain.Entities.{singular}.pas": entity,
        f"Domain/Blueprint.Domain.Interfaces.{singular}Repository.pas": port,
        f"Application/Blueprint.Application.{name}.Types.pas": types,
        f"Application/Blueprint.Application.{name}.Create{singular}.pas": create,
        f"Application/Blueprint.Application.{name}.List{name}.pas": listing,
        f"Desktop/Blueprint.Desktop.{name}.Controller.pas": controller,
        "README.md": doc,
    }


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--name", required=True, help="Pascal module name e.g. Suppliers")
    p.add_argument("--route", required=True, help="lowercase REST route e.g. suppliers")
    p.add_argument("--dry-run", action="store_true")
    args = p.parse_args()
    if not NAME.fullmatch(args.name) or not ROUTE.fullmatch(args.route):
        p.error("Invalid name or route; expected Suppliers and suppliers")
    out = ROOT / "src" / "generated" / args.name
    files = render(args.name, args.route)
    paths = [out / name for name in files]
    if any(path.exists() for path in paths):
        p.error("Module already exists; existing code will not be overwritten")
    for path in paths:
        print(path.relative_to(ROOT))
    if args.dry_run:
        print("DRY RUN: no files written.")
        return 0
    for path, content in zip(paths, files.values()):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8-sig", newline="\n")
    print(f"Created {len(paths)} starter files. Add units to Delphi projects after IDE verification.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
