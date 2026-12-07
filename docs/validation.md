# Verification ledger

**Current state:** the feature-first refactor (ADR-0005) is in progress. The six
projects (`Blueprint.Tests`, `Blueprint.Persistence.Tests`, `Blueprint.Api.Tests`,
`Blueprint.Desktop.Tests`, `Blueprint.Api.Server`, `Blueprint.Desktop`) compile
headlessly with Delphi 13, the four DUnitX suites pass with per-test leak
detection and the integration runner passes 51 live HTTP assertions against a
disposable Firebird database (see the newest dated section below). Visual
review and IDE/designer inspection remain open and are the owner's gate. No
definitive release has been published.

## Validation profiles

| Command | What it does |
|---|---|
| `python scripts/validate.py fast` | Namespace, architecture boundaries, DFM, icon names and generator dry run; no compiler. |
| `python scripts/validate.py regression` | `fast` + the DUnitX executable named by `BLUEPRINT_TEST_EXE`; fails with **NOT VERIFIED** if absent. |
| `python scripts/validate.py full` | `regression` + `scripts/integration.ps1`: fresh disposable Firebird database, migrations, bootstrap and live HTTP assertions. Fails with **NOT VERIFIED** if a required artifact, Firebird runtime or compiler output is missing. |

## Visual inspection, authorized by the owner for this session (2026-12-07)

The deployed desktop was driven by window messages and captured with PrintWindow.
Seen at 125% scale: login, dashboard, collapsed sidebar, customers, users list and
new-user editor, new-role editor, settings (dark; customers also light). Fixed:
clipped labels, covered search box, native font size, dark scroll bars, combo and
check box, truncated column, editor row order.

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | compiled; only the upstream Rhema H2219 hint. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **24 passed, 0 failed, 0 leaked**. |
| `python scripts/validate.py fast` | **FAST PASS**. |

Not verified: hover effect, edit of an existing record, audit and log screens,
IDE designer.

## Collapsible sidebar and metric cards (2026-12-07)

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | compiled; only the upstream Rhema H2219 hint. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **24 passed, 0 failed, 0 leaked**. |
| `python scripts/validate.py fast` | **FAST PASS**. |
| `scripts/deploy-local.ps1 -SkipBuild` | deploy updated. |

Not verified: visual result, hover effect and IDE designer (owner review).

## Editor order, spacing and visual styles (2026-12-07)

Owner screenshots: reversed editor fields, touching controls, unthemed native controls.

| Command | Result |
|---|---|
| `scripts/deploy-local.ps1` | built; only the upstream Rhema hint; the desktop exe embeds the Common-Controls 6 manifest. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **23 passed, 0 failed, 0 leaked**. |
| `python scripts/validate.py fast` | **FAST PASS**. |

Not verified: visual layout (owner review; no GUI launch).

## Spacing and theme fixes (2026-12-07)

TPanel hosts replaced by transparent Rhema cards (now banned by check_dfm.py).

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | compiled; only the upstream Rhema H2219 hint. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **23 passed, 0 leaked**. |
| `python scripts/validate.py fast` | **FAST PASS**; DFM checks PASS. |
| `scripts/deploy-local.ps1` | deploy updated. |

Not verified: visual layout (owner review; no GUI launch).

## Login redesign and one-step launcher (2026-12-07)

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | compiled; only the upstream Rhema H2219 hint. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **23 passed, 0 leaked**. |
| `scripts/deploy-local.ps1` (no arguments) | built and deployed. |
| `python scripts/validate.py fast` | **FAST PASS**. |

Not verified: `iniciar.cmd` / `-Run` and the login layout (no GUI launch).

## Default API port 8095 (2026-12-07)

Port 8080 on the development machine is held by an IIS site.

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | compiled; only the upstream Rhema H2219 hint. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **23 passed, 0 leaked**. |
| `python scripts/validate.py fast` | **FAST PASS**. |
| `scripts/deploy-local.ps1`, then API started without a port argument | `/health` 200 and login `test`/`test` 200 on 8095. |

## Password minimum length removed (2026-12-07)

Owner request: passwords need only be non-empty (maximum 128).

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Workhema-vcl` | compiled; only the upstream Rhema H2219 hint. |
| `-Run` CoreTests / ApiTests / DesktopTests / PersistenceTests (fresh database) | **38 / 7 / 23 / 6 passed, 0 leaked**. |
| `scripts/integration.ps1` | **INTEGRATION PASS: 51 assertions**. |
| `python scripts/validate.py fast` | **FAST PASS**. |
| `scripts/deploy-local.ps1 -Reset`, then headless login `test`/`test` | deploy created; HTTP 200 with token. |

Not verified: `iniciar.cmd` and the desktop (no GUI launch).

## Local test deployment (2026-12-07)

| Command | Result |
|---|---|
| `scripts/deploy-local.ps1 -RhemaVclRoot C:\Work\rhema-vcl -Reset`, then `-SkipBuild` | deploy folder created; second run succeeded on the existing database. |
| Deployed API: login `test`/`test`, list customers and roles | login OK; 6 customers, 2 roles. |

Not verified: `iniciar.cmd` and the desktop (no GUI launch).

## Refactor phase 6 (part 2) — feature generator, ADR-0006 (2026-12-07)

`scripts/new_feature.py` copies the Customers slice; the old generators and
`templates/` were removed. The checker now treats any unknown segment as a
feature (before, rules did not see features missing from its alias table).
ADR-0006: Trysil provides the connection only; the Customer row mapping was
removed.

Generated sample (`Supplier`/`Suppliers`, temporary git worktree, discarded):

| Command | Result |
|---|---|
| `python scripts/validate.py fast` | **FAST PASS**; architecture findings: none. |
| `scripts/build.ps1 -Target All` | compiled; only the upstream Rhema hint. |
| `scripts/build.ps1 -Target CoreTests -Run` | **51 found, 51 passed, 0 leaked**. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **24 found, 24 passed, 0 leaked**. |
| `scripts/migrate-test-db.ps1 -Create` | migrations 001–004 applied. |

Not verified for the sample: live HTTP calls to the generated routes, the
generated repository SQL at run time, and the visual layout.

Repository after the Trysil mapping removal (2026-12-07):

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Workhema-vcl` | compiled; only the upstream Rhema hint. |
| `-Run` CoreTests / ApiTests / DesktopTests / PersistenceTests (fresh database) | **38 / 7 / 23 / 6 passed, 0 leaked**. |
| `scripts/integration.ps1` | **INTEGRATION PASS: 51 assertions**. |
| `python scripts/validate.py fast` | **FAST PASS**; architecture findings: none. |

## Refactor phase 6 (part 1) — per-feature tests, blocking rules (2026-12-07)

Checker rules R1–R5, R7, R8, R11 and R12 are now `enforce` (R9 and R10 stay
`report`). `Blueprint.Management.Tests` was split into one fixture per feature
with shared fakes; the 16 test methods are unchanged.

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target CoreTests -RhemaVclRoot C:\Work\rhema-vcl -Run` | **38 found, 38 passed, 0 leaked**. |
| `python scripts/validate.py fast` | **FAST PASS**; architecture findings: none. |

**Still open in phase 6:** the feature generator for this structure
(`new_module.py`/`new_screen.py` still emit the old `src/generated` layout) with
a compiled generated sample.

## Refactor phase 5 — feature-first infrastructure (2026-12-07)

`Blueprint.Infrastructure.Management`, `.Persistence` and `.Passwords` were
replaced by `Infrastructure.Core.Persistence` (connection, `TRequestPersistence`,
`IDbSession`), `Infrastructure.Core.Repository` (`TSqlRepository`) and one
repository or queries unit per feature. The Customer write repository is now
`TCustomerRepository`, separate from the request persistence. Repositories hold
only `IDbSession`, which removes the object + keep-alive pair of
`TScopedRepository`. SQL statements are unchanged.

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Workhema-vcl` | all targets compiled; no errors/warnings/hints in repository code; only the upstream Rhema `SelectColumn` hint (H2219). |
| `scripts/build.ps1 -Target CoreTests -Run` | **38 found, 38 passed, 0 leaked**. |
| `scripts/build.ps1 -Target ApiTests -Run` | **7 found, 7 passed, 0 leaked**. |
| `scripts/build.ps1 -Target DesktopTests -Run` | **23 found, 23 passed, 0 leaked**. |
| `scripts/build.ps1 -Target PersistenceTests -Run` (fresh DB `verify-infra.fdb`, migrations 001–003) | **6 found, 6 passed, 0 leaked**. |
| `scripts/integration.ps1` | **INTEGRATION PASS: 51 assertions**. |
| `python scripts/validate.py fast` | **FAST PASS**; architecture findings: **none**. |

Desktop not launched. Switching every checker rule to `enforce` is phase 6.

## Refactor phase 4 — feature-first API (2026-12-07)

Phase 3 (remaining desktop features) had already been completed inside phase 2;
the checker reports no desktop findings.

The API moved to `src/api/<Core|Feature>/`. `Blueprint.Api.Scope` (service
locator with 19 use-case getters) and `Blueprint.Api.Contracts` (wire records
of every feature) were deleted.

- **Core:** `Transport`, `Errors` (error envelope), `Middleware`
  (`TApiRequestMiddleware`), `Host`, and `RequestContext`
  (`TApiRequestContext`: opaque persistence, token, correlation id, identity,
  policy, log sink; `IApiRequestComposition`). Core names no feature and no
  infrastructure class.
- **Each feature** (`Customers`, `Users`, `Roles`, `Identity`, `Audit`, `Logs`,
  `Dashboard`, `Preferences`; `Health` controller only; `Bootstrap` module
  only) owns its `Contracts`, `Controller` and `Module`. The module composes
  each use case from the request context; the action frees it in
  `try/finally`. `TObservabilityController` was split into the Audit, Logs and
  Dashboard controllers (routes unchanged).
- **Composition:** `Blueprint.Api.Modules` (`TApiComposition`) creates the
  request persistence and log sink and delegates authentication to the
  Identity module. It is not edited per feature.
- **Ownership:** O4 fixed (see MEMORY-MANAGEMENT). Dext DI for use cases was
  **not** adopted; the Scoped-with-request-context spike remains open.

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | all targets compiled; zero errors/warnings/hints in repository code; only the upstream Rhema `SelectColumn` hint (H2219, ×2). |
| `scripts/build.ps1 -Target ApiTests -Run` | **7 found, 7 passed, 0 leaked**. |
| `scripts/build.ps1 -Target CoreTests -Run` | **38 found, 38 passed, 0 leaked**. |
| `scripts/integration.ps1` | **INTEGRATION PASS: 51 assertions**; migrations 001–003 on a fresh disposable database; no leak report on stderr. |
| `python scripts/validate.py fast` | **FAST PASS**; checker report `R3=1, R10=1` (both `Infrastructure.Management`, phase 5); 0 API findings (was `R1=3, R3=3, R5=8, R10=2`). |

Compiled by `-Target All` but not run in this phase: `PersistenceTests`
(the only infrastructure change is the new `RequestPersistenceOf` function,
exercised by the integration run) and `DesktopTests` (no desktop source
changed).

## Refactor phase 2 — feature-first desktop (2026-12-07)

The desktop moved to `src/desktop/<Core|Shell|Feature>/`.
The aggregators `Desktop.Api` (every HTTP call), `Desktop.Grid.Adapter` (every
grid's columns and rows), `Desktop.Navigation` and the `case Tag of` tables in
`Main` were deleted.

- **Core** is generic. It contains:
  - `Http`: transport only, with no resource paths.
  - `Errors`, `Records`: RTTI record↔JSON mapping.
  - `Grid`: the generic `TGridBinder`.
  - `Paging`, `Session`.
  - `Screens`: `TBlueprintFrame` with a class-level `Descriptor`.
  - `Modules`: `TModuleRegistry`, which rejects empty or duplicate routes.
  - `NavButton`.
- **Each feature** owns:
  - its gateway, with its paths and payload records;
  - its controller, which takes the gateway interface by constructor;
  - its frame, which overrides `Start`/`Descriptor`. Its grid columns are now serialized in the DFM.
- **Navigation:**
  - Menu buttons are `TBlueprintNavButton` (a `TRhemButton` subclass) with a published `Route`. `Tag` and `HelpKeyword` are not used.
  - `Blueprint.Desktop.Modules` is the only registration point. The shell names no feature; the theme store is injected through a factory.
- **Design-time packages:**
  - `packages/BlueprintDesktopR` and `BlueprintDesktopD` register the button in the IDE palette.
  - The headless build sends their output to `build\Win32\{bpl,dcp}`.
  - IDE installation is a manual step: [guides/desktop-components.md](guides/desktop-components.md).

Defects found and fixed while porting:
- The Users screen requested `page_size=200` for the role checklist. The API caps the page size at 100, so the checklist never loaded. The gateway now pages through the roles.
- The old `PageQuery` joined query parameters with `,` instead of `&`.

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | six projects + two packages compiled; zero warnings/hints in repository code; only the upstream Rhema `SelectColumn` hint (H2219). |
| `scripts/build.ps1 -Target Packages` | `BlueprintDesktopR370.bpl`, `BlueprintDesktopD370.bpl` in `build\Win32\bpl`; nothing written to the IDE's public folders. **Not installed in the IDE; designer registration not verified** (manual step). |
| `scripts/build.ps1 -Target CoreTests -Run` | **38 found, 38 passed, 0 leaked**. |
| `scripts/build.ps1 -Target PersistenceTests -Run` (fresh DB `phase2.fdb`) | **6 found, 6 passed, 0 leaked**. |
| `scripts/build.ps1 -Target ApiTests -Run` | **7 found, 7 passed, 0 leaked**. |
| `scripts/build.ps1 -Target DesktopTests -RhemaVclRoot C:\Work\rhema-vcl -Run` | **23 found, 23 passed, 0 leaked**. These cover the controllers with fake gateways, record mapping, and the navigation registry: every button route is registered and vice versa, and duplicates are rejected. |
| `scripts/integration.ps1` | **INTEGRATION PASS: 51 assertions**. |
| `python scripts/validate.py fast` | **FAST PASS**; checker report `R1=3, R3=4, R5=8, R10=3`. This leaves 0 desktop findings and 0 enforced violations. R2 now exempts registration points, and R8 accepts a screen's own `<Screen>.Controller`. |

The desktop was **not launched**. Visual review of the ported screens is the owner's gate: grid columns from DFM, navigation and theme reload.

## Refactor phase 1 — feature-first domain and application (2026-12-06)

Domain and application moved to `src/<ring>/<Feature|Core>/`. The domain
aggregators `Domain.Management`, `Domain.Ports`, `Domain.Errors`,
`Domain.Security` (dead) and `Domain.Audit` (dead) were deleted. Their contents
now live in `Domain.Core.{Errors,Paging,Persistence,Identity,Audit}` and in one
unit per feature port or record. `IObservabilityRepository` was split into
`IAuditWriter` (Core), `IAuditEventQueries`, `ISystemLogRepository` and
`IDashboardQueries`. The `*Dto` records left the domain under domain names
(`TAccount`, `TRole`, `TCustomerSummary`, ...). Errors are now a closed generic
hierarchy (`ENotFound`, `EVersionConflict`, ...), and the API maps each class to
one status. Infrastructure and API changed only enough to compile (phases 4 and
5 rewrite them).
`scripts/sync_project_units.py` now generates the `.dpr`/`.dproj` unit lists
from the feature folders, and `validate.py fast` runs its `--check`.

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | six projects compiled; zero warnings/hints in repository code; only the upstream Rhema `SelectColumn` hint (H2219). |
| `scripts/build.ps1 -Target CoreTests -Run` | **38 found, 38 passed, 0 leaked**. |
| `scripts/build.ps1 -Target PersistenceTests -Run` (fresh DB from `migrate-test-db.ps1 -Create`) | **6 found, 6 passed, 0 leaked**. |
| `scripts/build.ps1 -Target ApiTests -Run` | **7 found, 7 passed, 0 leaked**. |
| `scripts/build.ps1 -Target DesktopTests -RhemaVclRoot C:\Work\rhema-vcl -Run` | **8 found, 8 passed, 0 leaked**. |
| `scripts/integration.ps1` | **INTEGRATION PASS: 51 assertions**. |
| `python scripts/validate.py fast` | **FAST PASS**; project unit lists in sync; checker report `R1=3, R3=9, R5=25, R10=5, R12=8` (R7 cleared, R5 56 → 25), 0 enforced violations. |

## Refactor phase 0 — defects, leak detection, Dext lifecycle (2026-12-06)

Host: Delphi 13 (dcc32 37.0), Win32 Release, Firebird 5.0.4 embedded, Rhema VCL
v0.1.2 checkout at `C:\Work\rhema-vcl`. No GUI was launched; desktop screens
were instantiated from their DFMs without being shown (hidden utility window as
`Application.Handle`, no message loop, no input).

| Command | Result |
|---|---|
| `scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` (after deleting `build\Win32\dcu`) | six projects compiled; zero warnings/hints in repository code; only the upstream Rhema `SelectColumn` hint (H2219). |
| `msbuild Blueprint.groupproj /t:Build /p:Config=Release /p:Platform=Win32` (via `rsvars.bat`) | six projects compiled. Previously failed with MSB5016 (dots in target names), now fixed. |
| `scripts/build.ps1 -Target CoreTests -Run` | **38 found, 38 passed, 0 leaked**; no shutdown leak report. |
| `scripts/build.ps1 -Target PersistenceTests -Run` (fresh DB from `migrate-test-db.ps1 -Create`) | **6 found, 6 passed, 0 leaked**. |
| `scripts/build.ps1 -Target ApiTests -Run` (new) | **7 found, 7 passed, 0 leaked**: Dext scoped/transient/controller lifecycles measured. |
| `scripts/build.ps1 -Target DesktopTests -RhemaVclRoot C:\Work\rhema-vcl -Run` (new) | **8 found, 8 passed, 0 leaked**. Mutation check: removing the `FreeAndNil(FController)` of the Customers frame made the run fail (1 leaked test and "Unexpected Memory Leak" at shutdown). |
| `scripts/integration.ps1 -FirebirdRoot … -ApiExe …` | **INTEGRATION PASS: 51 assertions**. |
| `python scripts/validate.py fast` | **FAST PASS**; architecture fixtures 14/14; checker report `R1=3, R3=10, R5=56, R7=5, R10=4, R12=8`, 0 enforced violations. |

Leak detection is now real: before this phase the DUnitX runners linked no leak
monitor, so the historical "0 leaked" lines below did not measure anything.

Defects fixed: O1, O2, O3, O5, O6, O7 (see
[MEMORY-MANAGEMENT](architecture/MEMORY-MANAGEMENT.md#known-debt-audit-2026-12-13))
and O8, found by the new desktop tests: four frame DFMs declared
`ClientHeight`/`ClientWidth`/`TextHeight`, which `TFrame` does not publish, so
the Dashboard, Customers, Users and Audit screens raised `EReadError` when
opened. Also fixed: `migrate-test-db.ps1` resolved its default migrations path
from `$PSScriptRoot` inside `param()`, which is empty on PowerShell 5.1.

Upstream note (Rhema VCL v0.1.2, not patched here): `TRhemStatusIndicator`
auto-sizes through its parent's canvas while the DFM streams, so a frame that
contains one can only be created when `Application.Handle` (or a parent window)
exists.

## Evidence — Dext migration tree

Host: Windows 11, branch `feat/complete-demo`, commands run from
`C:\Work\delphi-ai-blueprint`. Only headless checks were run; no compiler, GUI or
full profile was invoked.

| Command | Actual result |
|---|---|
| `python scripts/validate.py fast` | **FAST PASS**, exit 0: `Architecture: PASS`; `DFM static checks: PASS`; `Rhema VCL icon names: PASS (63 pinned names)`; generator dry run produced only the expected files; `FAST PASS: source, boundaries and generator; no compiler invoked.` |

Build inputs (all ignored by git):

```powershell
powershell -NoProfile -File scripts/prepare-deps.ps1
powershell -NoProfile -File scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl
```

## Headless compilation of the Dext migration tree (2026-12-06)

Host: Windows 11, branch `feat/complete-demo`, Delphi for Win32 compiler
**37.0**, Release / Win32. Commands run from `C:\Work\delphi-ai-blueprint`
after `scripts/prepare-deps.ps1`. No GUI, IDE, browser or desktop application
was launched; only msbuild/dcc32 were executed.

| Command | Actual result |
|---|---|
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl` | PASS: all four projects built in one run — `3441` lines (Blueprint.Tests), `17310` (Blueprint.Persistence.Tests), `157701` (Blueprint.Api.Server), `46448` (Blueprint.Desktop) |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target HealthApi` | PASS: `157701 lines, 3.02 seconds, 6989344 bytes code, 179232 bytes data.` → `build/Win32/bin/Blueprint.Api.Server.exe` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target CoreTests` | PASS: `3441 lines, 0.22 seconds, 1955584 bytes code, 132600 bytes data.` → `Blueprint.Tests.exe` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target PersistenceTests` | PASS: `17310 lines, 0.67 seconds, 4099140 bytes code, 143384 bytes data.` → `Blueprint.Persistence.Tests.exe` |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target Desktop -RhemaVclRoot C:\Work\rhema-vcl` | PASS: `46448 lines, 0.62 seconds, 3510352 bytes code, 69328 bytes data.` → `Blueprint.Desktop.exe`; the only hint is the upstream `RhemaVCL.DataGrid.pas(209) H2219 SelectColumn` in Rhema VCL v0.1.2, not this repository |

Every error below was reproduced from the compiler output before the fix and
re-confirmed absent in the final run above:

- **`.dproj` without unit references.** `Blueprint.Api.Server.dproj` had zero
  `DCCReference` entries: the IDE listed no units and the omission hid errors
  that only appeared once dcc32 was invoked. Thirteen `DCCReference` entries
  (`Blueprint.Api.Scope`, `Transport`, `Middleware`, `Errors`, `Contracts`,
  `Server.Host` and the seven controllers) were added.
- **Missing unit mappings (`E2003`/`E2005`).** `Blueprint.Application.Customers.GetCustomer`
  did not map `Blueprint.Domain.Entities.Customer` (`TCustomer`);
  `Dashboard.GetDashboard` and `Preferences.GetPreferences`/`SavePreferences`
  lacked `Blueprint.Domain.Management` (`IObservabilityRepository`,
  `IUserPreferencesRepository`); `Api.Contracts` lacked
  `Blueprint.Application.Authentication.Types` (`TLoginResult`);
  `Api.Transport` lacked `Blueprint.Domain.Errors` (`EDomainValidation`).
  Units were also removed from the `implementation` clause where the same unit
  was added to the `interface` clause, to avoid `E2004 Identifier redeclared`.
- **Overloads without `overload;` (`E2267`/`E2254`).** `AccountOf` in
  `Users.Types` and `RoleOf` in `Roles.Types`.
- **Capturing `Result` in anonymous methods (`E2555`).** `CreateUser`,
  `UpdateUser`, `CreateRole` and `UpdateRole` assigned `Result` inside the
  `RunInTransaction` closure; each now builds a local DTO, assigns `Result`
  after the transaction.
- **Dext bootstrap signatures (`E2010`).** `IWebApplication.Builder` returns the
  `TAppBuilder` record, whose helper exposes only the `TClass` overload of
  `UseMiddleware`; the scope middleware is now registered through
  `App.Builder.Unwrap.UseMiddleware(...)`, the `IApplicationBuilder` interface.
  `UseServerFactory` expects a `TServerFactory` value, so the call became
  `App.UseServerFactory(LoopbackServerFactory())`.
- **`H2219` on the Trysil row type.** `FRowId` is referenced only through the
  `[TPrimaryKey]`/`[TColumn]` attributes; the hint is suppressed around the
  class declaration with `{$HINTS OFF}`/`{$HINTS ON}` and the reason is stated
  in a comment.

The guidelines now require this loop: [AGENTS.md](../AGENTS.md) — *Build
evidence (mandatory)*.

## Runtime verification of the Dext migration tree (2026-12-06)

Host: Windows 11, branch `feat/complete-demo`, same compiler 37.0
Release/Win32 build as above. Every command ran headlessly; no GUI, IDE or
desktop application was launched, and the integration runner kept its built-in
desktop skip (visual review is manual).

| Command | Actual result |
|---|---|
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target CoreTests -Run` | PASS: **38 tests found, 38 passed**, 0 failed/errored/ignored/leaked. |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target PersistenceTests -Run` with `BLUEPRINT_TEST_DB` and `BLUEPRINT_FB_CLIENT` pointing at a fresh migrated disposable database | PASS: **6 tests found, 6 passed**, 0 failed/errored/ignored/leaked. |
| `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/integration.ps1` | PASS: migrations `001`, `002`, `003` applied to a fresh database; **51 assertions PASS**; `INTEGRATION PASS: 51 assertions`; desktop launch skipped by policy. |
| `python scripts/validate.py fast` | **FAST PASS**, exit 0 (architecture, DFM, icon names, generator dry run). |
| `python scripts/validate.py full` with `BLUEPRINT_TEST_EXE` pointing at `build/Win32/bin/Blueprint.Tests.exe` | **FULL PASS**, exit 0: `FAST PASS`; DUnitX **38/38**; migrations `001`–`003`; **51 integration assertions PASS**; `FULL PASS: static checks, DUnitX, disposable Firebird, live API; desktop launch excluded (manual only).` |

The integration run covers health and anonymous 401; wrong-password 401; admin
login and 64-character token; `me`; permission catalog; `X-Request-Id` echo;
customer create `201` with `ETag "1"` and `Location`; `428`/`412` conditional
updates, version bump and `ETag "2"`; duplicate email `409`; seeded sort
ascending/descending/by email; stable pagination; unknown and injection-shaped
sort `422`; RBAC role/user flow with `403` denials; audit and technical log
visibility; oversized login `401`; dashboard counts; preferences
default/save/reload and invalid palette `422`; logout `204` then revoked token
`401`.

**Defect found and fixed during this pass.** Every request carrying
`Authorization: Bearer <token>` returned `401 Unsupported authorization scheme.`
with `WWW-Authenticate: Basic` before the Dext pipeline ran. The custom
loopback host (`src/api/Blueprint.Api.Server.Host.pas`) never assigned
`TIdHTTPServer.OnParseAuthentication`, so Indy parsed the header itself and
rejected the unknown scheme. The host now assigns a handler that sets
`Handled := True` — the same contract Dext's bundled Indy server uses — and the
API middleware authenticates the token. `me`, the permission catalog and every
authenticated customer call succeeded after the fix; the API was rebuilt with
`-Target HealthApi` (`157716 lines`) before re-running the suite.

## Historical evidence — pre-Dext tree (2026-12-06)

Host: Windows 11 Home Single Language, build 26300. Compiler: Embarcadero Delphi
for Win32 **37.0** at `C:\Program Files (x86)\Embarcadero\Studio\37.0`,
configuration **Release / Win32**. Branch: `feat/complete-demo`. Commands run
from `C:\Work\delphi-ai-blueprint`. These results describe the Horse tree before
the Dext migration and must be re-established afterwards.

| Command | Actual result |
|---|---|
| `powershell -NoProfile -File scripts/build.ps1 -Target CoreTests -Run` | PASS: **38 tests found, 38 passed**, 0 failed/errored/ignored/leaked. |
| `powershell -NoProfile -File scripts/build.ps1 -Target PersistenceTests -Run` with `BLUEPRINT_TEST_DB` and `BLUEPRINT_FB_CLIENT` | PASS: **6 tests found, 6 passed**. |
| `powershell -NoProfile -File scripts/test-migrations.ps1 -FirebirdRoot build/firebird-5.0.4-x86` | PASS: **5 migration scenarios**, including checksum rejection and rollback of failed DDL. |
| `powershell -NoProfile -File scripts/build.ps1 -Target HealthApi` | PASS: `build/Win32/bin/Blueprint.Api.Server.exe` compiled. |
| `powershell -NoProfile -File scripts/build.ps1 -Target Desktop -RhemaVclRoot C:\Work\rhema-vcl` | PASS: `build/Win32/bin/Blueprint.Desktop.exe` compiled against Rhema VCL v0.1.0. |
| `python scripts/validate.py full` with `BLUEPRINT_TEST_EXE` set to the built test executable | **FULL PASS**, exit 0: `FAST PASS`; DUnitX 38/38; migrations `001`, `002`, `003` applied to a fresh database; **52 integration assertions PASS**; `INTEGRATION PASS: 52 assertions`; `FULL PASS`. |

The integration run (`scripts/integration.ps1 -Port 0`) covers, against a
loopback server and a disposable database:

- health and anonymous 401; wrong password 401; admin login (64-character
  token); `me`; permission catalog (≥ 8 permissions);
- `X-Request-Id` echo; customer create 201 with `ETag "1"` and `Location`;
- PUT without `If-Match` → 428; stale `If-Match` → 412; matching `If-Match` →
  version 2 / `ETag "2"`; duplicate email → 409;
- deterministic seeded sort by `name` ascending, `-name` descending and `email`;
  echoed `sort` and `total`; stable two-page pagination; unknown field → 422;
  injection-shaped sort → 422;
- RBAC: a freshly created role with only `customers.read` permits listing and
  denies create, users, audit and roles (403);
- audit log contains the run's actions; technical log contains `server.starting`;
  oversized login (400 characters) → 401 (see corrections below);
- dashboard counts; preferences default `light`/`sage-green`, save
  `dark`/`ocean-blue`, reload, invalid palette → 422;
- logout 204 then `me` → 401; the desktop executable starts and stays alive for
  the smoke window.

The runner creates its database with `scripts/migrate-test-db.ps1 -Create`,
uses a random administrator login and password (`It-<guid>`, ≥ 12 characters),
removes `BLUEPRINT_ADMIN_PASSWORD` from the environment before starting the API,
runs the API bound to `127.0.0.1` on a free port, and deletes the disposable
database on exit unless `-KeepDatabase` is passed.

## Corrections verified during this pass

- **Login input of 400 characters produced a 500** (`EIBNativeException ...
  string right truncation, expected length 100`). The use case now rejects
  over-long login/password as 401 invalid credentials before touching Firebird;
  retest returns 401 and no `api.unhandled` row.
- **Duplicate customer email produced a 500** because Firebird 5's message
  wording was not recognised; integrity mapping now includes "duplicate value"
  and "unique index" and returns 409.
- **Unhandled 500s are now logged** as `ERROR api.unhandled` with the request
  correlation ID through a best-effort `TApiScope.LogEvent`; a fresh database
  also records an `INFO server.starting` lifecycle row so the technical log is
  never empty.
- **Sort fields are whitelisted per resource** with a key-column tiebreak, so
  ordering is deterministic and unknown/injection-shaped tokens answer 422.

## Dependencies

Verified (historical, pre-Dext): Horse **3.3.16** (commit
`1a4157e0897a0d483ce02da1a15cdeff377e737f`, MIT); Trysil **v2.1.0** (commit
`5db6fdbc37dc446a7bf4c364fd7dda2e9083e92a`, BSD-3-Clause); Firebird
**5.0.4.1812 x86** official ZIP SHA256
`e46747ee167fb0b305bf2a7cec70964fa2499f58a7e5f89e64ff0ebac8f4768a`; Rhema VCL
checkout at tag **v0.1.0**, read as a pinned external dependency and never
copied into this repository.

Pinned for the current tree: Dext **v1.0.1** (commit
`27039a5f5d796f2ee86876f5ae81c0459ae17673`, Apache-2.0) — sources prepared and
compiled headlessly against the four projects (see the Dext migration section
above).

Artifacts (ignored): `build/Win32/bin/*.exe`, downloaded runtime in
`build/firebird-5.0.4-x86`, disposable databases in `build/database-tests`.

## DFM and project-file corrections (2026-12-06)

- Root `TabOrder` removed from the seven desktop frame DFMs and the screen
  template; the IDE's *"Property TabOrder does not exist"* designer error no
  longer has a source. `python scripts/check_dfm.py` now rejects a root object
  that declares `TabOrder`, and the rule is recorded in
  [desktop-crud-lifecycle](standards/desktop-crud-lifecycle.md).
- The four `.dproj` files were minimal hand-written MSBuild files declaring
  `<ProjectVersion>20.3</ProjectVersion>` and no `ProjectExtensions` block.
  Delphi 13 (Studio 37.0) writes `20.4` — confirmed in
  `Project6.dproj` created by the same IDE — and access-violates in
  `Xml.XMLIniFile.FindXmlNodeOrAdd` when saving such a project during
  Compile All. They were rewritten to the IDE-native structure (version `20.4`,
  personality/`BorlandProject`, `DCCReference` entries, Base/Debug/Release
  configurations) with the original search paths, namespaces, output folders
  and `DCC_DebugInformation` preserved.
- Verified headlessly: each rewritten `.dproj` parses as XML, declares
  `ProjectVersion=20.4`, and every `DCCReference` path resolves on disk;
  `python scripts/validate.py fast` → **FAST PASS**. At that point no Delphi
  compiler had been invoked; the later headless compilation pass documented
  above supersedes this item (the IDE designer gate remains the owner's).
- `Blueprint.groupproj` was left in the pre-20.4 group format: a `PropertyGroup`
  carrying `<ProjectVersion>20.2</ProjectVersion>`,
  `<Borland.Personality>Default.Personality</Borland.Personality>` and
  `<Borland.ProjectType>DefaultProjectGroupType</Borland.ProjectType>`.
  Delphi 13 loads it through the newer group model and raises
  **Invalid class typecast** in `MSBuildNodes.TPropertyGroup.Get`
  (`System.@AsClass`, `ProjectModule.TBaseProject`). A first attempt that
  dropped `ProjectVersion` and used only the 37.0 build-script shape
  (`BuildRTLGroup.groupproj`) loaded without the dialogue but listed **no
  projects**, because that shape omits the `DefaultProjectGroup` list the IDE
  reads. The file now keeps the group dialect (personality/project type inside
  `ProjectExtensions`, `DefaultProjectGroup` with the four `Item`s) with
  `<ProjectVersion>20.4</ProjectVersion>` in the `PropertyGroup`, matching the
  `.dproj` family Delphi 13 writes, and adds the per-project
  `Build`/`Clean`/`Make` targets plus the aggregate ones. Same four projects,
  same GUID; no project content changed.
  Headless evidence: the file parses as XML (4 `<Projects>` items, 4
  `DefaultProjectGroup` items) and `python scripts/validate.py fast` →
  **FAST PASS**. The IDE was not opened, so the final confirmation is the
  owner's manual check.

- The same 20.3 defect was corrected in the owner's local
  `C:\Work\rhema-vcl` checkout (five owned project files). There, unlike the
  blueprint, the Delphi 13 compiler **was** invoked headlessly:
  `python scripts/validate.py fast` → PASS with the Theme tests compiled and
  2/2 passed; `scripts\build.ps1 -Target Gallery` and `-Target Demo` both
  compiled; `msbuild packages\RhemaVCLR.dproj` and `RhemaVCLD.dproj`
  (`/t:Build /p:Config=Release /p:Platform=Win32`) both succeeded and
  regenerated `RhemaVCLR370.bpl`/`.dcp` and `RhemaVCLD370.bpl`/`.dcp`. No IDE
  interaction or package registration was performed. The correction is published
  in Rhema VCL **v0.1.1** (tag pushed 2026-12-06), followed by **v0.1.2**, a
  sample-only patch that wires the ComponentGallery filter/columns/export/refresh
  buttons. v0.1.0 still carries the 20.3 project files.
- Grid toolbar actions (**v0.1.2 work**): the Customers reference screen and the
  `templates/screens/crud-list` template now expose filter, columns and export
  next to refresh, and start the grid in `dmClient` (bounded 100-row page),
  switching to `dmServer` only when the API total exceeds the loaded rows. This
  is what makes `ShowFilterPanel` functional. Remaining `RhemAliceFood.UI.*`
  imports were replaced with `RhemaVCL.*`, and `Blueprint.Desktop.Main.pas` /
  `Blueprint.Desktop.Settings.View.pas` gained the `RhemaVCL.Theme` and
  `RhemaVCL.Dialog` imports they were missing.
  `python scripts/validate.py fast` → **FAST PASS**; then
  `scripts\build.ps1 -Target Desktop -RhemaVclRoot C:\Work\rhema-vcl` compiled
  `Blueprint.Desktop.dproj` with compiler 37.0 (Release, Win32; only the
  pre-existing `SelectColumn` hint). No GUI was launched; the IDE/designer and
  visual gate remains the owner's.

## Limits and outstanding gates

- **Visual evidence is not executed.** Designer inspection, palette switching and
  light/dark screenshots remain the separate final gate; no iterative screenshot
  loop is used as development validation.
- TLS termination, cookie/CSRF policy and external network hardening are not
  implemented; the API binds loopback only and is a demo, not a production
  service.
- Linux/other compiler editions are unverified; the blueprint targets Delphi 13
  Florence Win32 on Windows.
- The Firebird download is prepared by script and never committed.
- **No definitive release/tag is published without the owner's authorization.**

Do not state that code is compiled, IDE-validated or production-ready without
matching host evidence recorded above.
