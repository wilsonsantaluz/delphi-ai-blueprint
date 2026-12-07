# Feature structure

Normative for new code ([ADR-0005](adr/0005-feature-first-architecture.md)).
Names: [NAMING-CONVENTIONS](NAMING-CONVENTIONS.md). Allowed references:
[DEPENDENCY-RULES](DEPENDENCY-RULES.md).

## Target tree

```
src/
  domain/
    Core/            Errors, Paging (TPageQuery, TPage<T>), UnitOfWork (IUnitOfWork, IIdGenerator), Audit (IAuditWriter)
    Identity/        Identity, Sessions, Passwords (ports), Permissions (catalog — registration point)
    <Feature>/       <Entity>, Repository (ports for the feature)
  application/
    Core/            Authorization (IIdentityPolicy), Transactions (RunInTransaction)
    <Feature>/       Types, one unit per use case (Create<Entity>, Update<Entity>, Delete<Entity>, Get<Entity>, List<Feature>)
  infrastructure/
    Core/            Persistence (connection, UoW, ids, audit — no entity), Repository (base: paging, sort whitelist)
    Security/        Passwords
    <Feature>/       Repository
  api/
    Core/            Host, Middleware, Transport, Errors, RequestContext
    <Feature>/       Contracts, Controller, Module
    Blueprint.Api.Modules.pas          request composition (persistence, log, authentication)
    Blueprint.Api.Server.dpr
  desktop/
    Core/            Http, Session, Grid (TGridBinder<T>, TGridRowMapper<T>), ListController (TListController<T>), Frame, Screens
    Shell/           Main (.pas/.dfm), Login (.pas/.dfm)
    <Feature>/       Gateway, Grid, Controller, Frame (.pas/.dfm), Module
    Blueprint.Desktop.Modules.pas      registration point
    Blueprint.Desktop.dpr
tests/delphi/
  Core/  <Feature>/  Architecture/
database/migrations/                  NNN_name.sql
```

Features today: `Customers`, `Users`, `Roles`, `Identity` (login, sessions,
permissions), `Audit`, `Logs`, `Dashboard`, `Preferences` (desktop screen:
`Settings`).

## What a feature contains

A feature includes only the roles it needs. A read-only screen has no edit use
cases; a feature without persistence has no repository.

| Ring | Role | Responsibility | Must not |
|---|---|---|---|
| domain | `<Entity>` | identity, invariants, behavior; raises `Domain.Core.Errors` | know persistence, HTTP or JSON |
| domain | `Repository` | ports the feature needs (commands and queries) | expose FireDAC, SQL or rowid |
| application | `Types` | typed inputs and results (`TCreate<Entity>Input`, `T<Entity>Result`, `TPage<T<Entity>Result>`) | contain JSON or storage types |
| application | use case | `Execute` with permission check, transaction, audit | commit inside repositories; call other use cases' internals |
| infrastructure | `Repository` | implements the domain ports with parameterized SQL and a sort whitelist | begin/commit transactions; hold its own connection |
| api | `Contracts` | wire records and explicit mapping from application results | contain business rules |
| api | `Controller` | Dext attribute controller: bind, call one use case, return `IResult` | build SQL, construct repositories, name an action `Create` |
| api | `Module` | registration point: class functions that compose each use case from `TApiRequestContext` (caller owns the result) | be referenced outside its own feature's controller and the composition root (`Api.Modules`, `.dpr`) |
| desktop | `Gateway` | `I<Feature>Gateway` + HTTP implementation; JSON ⇄ typed rows | hold UI state |
| desktop | `Grid` | `T<Entity>GridMapper` (row → grid JSON, key) | define columns in code if the DFM can hold them |
| desktop | `Controller` | browse/edit state, paging policy, validation feedback, commands | touch VCL controls, JSON or HTTP directly |
| desktop | `Frame` (.pas/.dfm) | passive view: fixed layout in DFM, render, forward events | call HTTP, parse JSON, decide paging, apply business rules |
| desktop | `Module` | `TScreenDescriptor` (id, title, icon, permission, frame class) | create anything at unit initialization |
| tests | `<Feature>/…Tests` | domain, use cases with fakes, desktop controller with fake gateway | open a VCL window or a business database |

## Adding a feature (checklist)

1. Migration `database/migrations/NNN_<feature>.sql`: additive; no
   `COMMIT`/`ROLLBACK`/`CONNECT`; never edit a shipped migration.
2. Domain: entity and ports in `src/domain/<Feature>/`; permission codes in the
   permission catalog.
3. Application: `Types` and one unit per use case.
4. Infrastructure: repository in `src/infrastructure/<Feature>/`.
5. API: `Contracts`, `Controller`, `Module` in `src/api/<Feature>/`; `uses` +
   `DCCReference` in the API project (`scripts/sync_project_units.py`).
   Controllers are discovered by RTTI; `Blueprint.Api.Modules` is not edited.
6. Desktop: `Gateway`, `Grid`, `Controller`, `Frame` (.pas/.dfm), `Module`;
   one line in `Blueprint.Desktop.Modules`; menu button in the Main DFM with
   `HelpKeyword = '<screen-id>'`; `uses` + `DCCReference` + `<Form>` in the
   desktop project.
7. Tests in `tests/delphi/<Feature>/`; update `docs/api/contracts.md` and
   `docs/api/openapi.yaml`.
8. Build evidence (AGENTS.md): `scripts/build.ps1 -Target All`, DUnitX,
   `scripts/integration.ps1` when the HTTP surface changed, and
   `python scripts/validate.py fast`.

If step 5 or 6 forces an edit to any other shared unit, stop. Either that unit
is an aggregator (see below), or the change belongs in Core as a generic type.

## Migration debt

Legacy units that concentrate several features. They may only shrink. While a
planned registration point does not exist, the unavoidable per-feature edit
goes into the legacy unit, and the commit says so.

| Legacy unit | Problem | Target |
|---|---|---|
| ~~`Blueprint.Domain.Management`~~ | DTOs, ports, exceptions, password service and permission catalog of six features (fan-in 36) | **removed** (phase 1): `Domain.Core.Paging`, `Domain.Core.Errors`, `Domain.<Feature>.*`, `Domain.Identity.*` |
| ~~`Blueprint.Domain.Ports`~~ | Customer port mixed with cross-cutting ports | **removed** (phase 1): `Domain.Core.UnitOfWork`, `Domain.Core.Audit`, `Domain.Customers.Repository` |
| ~~`Blueprint.Domain.Errors`~~ + exceptions in `Domain.Management` | two overlapping hierarchies | **removed** (phase 1): `Domain.Core.Errors` (closed hierarchy, mapped by base class) |
| ~~`Blueprint.Infrastructure.Management`~~ | six repositories | **removed** (phase 5): `Infrastructure.Core.Repository` + `Infrastructure.<Feature>.Repository`/`Queries` |
| ~~`Blueprint.Infrastructure.Persistence`~~ | connection, UoW, ids, audit **and** the Customer repository | **removed** (phase 5): `Infrastructure.Core.Persistence` + `Infrastructure.Customers.Repository` |
| ~~`Blueprint.Api.Scope`~~ | service locator with 19 use-case getters | **removed** (phase 4): `Api.Core.RequestContext` + `Api.<Feature>.Module` + `Api.Modules` |
| ~~`Blueprint.Api.Contracts`~~ | wire records and mappers of every feature | **removed** (phase 4): `Api.<Feature>.Contracts`; error envelope in `Api.Core.Errors` |
| ~~`Blueprint.Desktop.Api`~~ | one HTTP client class with 25 methods of 7 features | **removed** (phase 2): `Desktop.Core.Http`, `Desktop.Core.Session`, `Desktop.<Feature>.Gateway` |
| ~~`Blueprint.Desktop.Grid.Adapter`~~ | `ShowCustomers`, `ShowUsers`, … in one class | **removed** (phase 2): `Desktop.Core.Grid` + `Desktop.<Feature>.Grid` |
| ~~`Blueprint.Desktop.Main`~~ | `case` tables over screen numbers, palette mapping | **removed** (phase 2): `Desktop.Shell.Main` + `Desktop.Core.Screens` + `Desktop.Modules`; palette → `Settings` |
| ~~`Blueprint.Desktop.Navigation`~~ | title/icon `case` tables | **removed** (phase 2): data in `TScreenDescriptor` |
| ~~`tests/delphi/Blueprint.Management.Tests`~~ | one fixture for six features | **removed** (phase 6): `tests/delphi/<Feature>/` + `tests/delphi/Support/Blueprint.Tests.Fakes` |
| `scripts/new_module.py`, `scripts/new_screen.py` | generate a different layout, no registration, output to `src/generated` | one feature generator for this structure (see the `delphi-feature-scaffolding` skill) |

Flat folders (`src/domain`, `src/application`, …) are moved into
`<Feature>/`/`Core/` together with the split, one feature per commit, with the
`.dproj` paths updated in the same commit.
