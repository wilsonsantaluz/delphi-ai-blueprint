# Creating a real project from the blueprint

This blueprint is meant to be *forked*, not imported as a library. The demo
modules are examples; a real project replaces their domain while keeping the
boundaries, lifecycle and validation habits.

## 1. Copy the repository

```powershell
git clone https://github.com/wilsonsantaluz/delphi-ai-blueprint.git my-product
cd my-product
git remote set-url origin https://github.com/<you>/my-product.git
```

Keep the MIT license and attribution for the blueprint parts you retain. Rhema
VCL is a separate MIT dependency: point `RHEMA_VCL_ROOT` at your own checkout
and never copy its source or resources here.

## 2. Rename the namespace

All units use the `Blueprint.` prefix. Rename consistently across
`src/`, `tests/` and the `.dpr`/`.dproj` files:

```powershell
# Review first, then run (PowerShell 5.1).
Get-ChildItem -Recurse -Include *.pas,*.dpr,*.dproj,*.dfm |
  Select-String -Pattern '\bBlueprint\.' -List
```

Update `DCC_UnitSearchPath`, `DCC_Namespace` and the `RegisterClasses` calls in
`Blueprint.Desktop.dpr` (DFM streaming depends on registered class names). Run
`python scripts/validate.py fast`; it enforces the `Blueprint.` unit namespace,
so update `scripts/validate.py` to your own prefix in the same commit.

## 3. Model your domain first

- Put entities, invariants, DTOs and repository interfaces in `src/domain`.
- Put use cases and authorization in `src/application`; they own transaction
  boundaries and must not reference Dext, FireDAC, Trysil or VCL.
- Implement repository interfaces in `src/infrastructure`.
- Keep UUID external identity and integer optimistic versions; never expose
  Trysil rowids.

Read [architecture rules](../standards/architecture-rules.md) and
[persistence](../architecture/persistence.md) before writing SQL.

## 4. Add a feature

```powershell
python scripts/new_feature.py --name Supplier --plural Suppliers --dry-run
python scripts/new_feature.py --name Supplier --plural Suppliers
```

The copy of the Customers slice covers domain, application, infrastructure,
API, desktop screen, migration, tests, permissions and menu button. Then:

1. Adapt fields, validations, SQL and captions, including the new migration.
2. Update `docs/api/contracts.md`, `docs/api/openapi.yaml` and the use-case
   document.
3. Build and test (`scripts/build.ps1 -Target All`).

## 5. Review the screen

Follow [desktop CRUD lifecycle](../standards/desktop-crud-lifecycle.md) and
[design system](../standards/desktop-design-system.md). Check the shell layout
and the new screen in the IDE.

## 6. Prepare the real database

The demo installation path is intentionally disposable. For a real deployment:

- decide who owns backups and the Firebird server/embedded lifecycle;
- review `docs/architecture/persistence.md` and the migration runner's limits;
- run migrations through your own change-control process, not by editing
  `build` databases;
- bootstrap the first administrator with operator-supplied credentials and then
  remove the environment variables.

## 7. Prove it

```powershell
python scripts/validate.py fast
$env:BLUEPRINT_TEST_EXE = (Resolve-Path build\Win32\bin\Blueprint.Tests.exe)
python scripts/validate.py full
```

Update `docs/validation.md` with the exact commands and observed output. The
definition of done for a module is: migration applied, use case tested,
permission enforced, API contract documented, desktop screen usable, and
integration assertions passing — not just “it compiles”.
