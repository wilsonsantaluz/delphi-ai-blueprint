# Changelog

## Unreleased — Dext migration and modular refactor

- Replaced Horse with pinned **Dext v1.0.1** as the sole HTTP framework (ADR 000); removed Horse from active code, dependencies, builds, generators and current docs.
- API split into per-module attribute controllers under `src/api` (auth, customers, users, roles, audit, observability, preferences, health) with a Dext composition root and middleware.
- Application layer split into one explicit use-case class/unit per business operation; aggregate `Administration`/`Customers` units removed.
- Desktop refactored to one PAS/DFM view plus dedicated controller per screen (dashboard, customers, users, roles, audit, logs, settings); aggregate `Screens`/`Controllers` units removed; `Main` is a navigation host only.
- Generators, static architecture/DFM checks and build scripts updated for Dext and the per-screen structure; integration runner no longer launches the desktop.
- Grid toolbar demonstration: the Customers reference screen and the `crud-list` template now wire Rhema VCL filter, columns and export actions (`ShowFilterPanel`, `ShowColumnChooser`, `ExportWithDialog`) next to refresh, and load a bounded 100-row client page first, switching the grid to `dmServer` only when the API total exceeds the loaded rows — the condition under which `ShowFilterPanel` is available.
- Remaining `RhemAliceFood.UI.*` imports replaced with `RhemaVCL.*`; `Blueprint.Desktop.Main.pas` and `Blueprint.Desktop.Settings.View.pas` gained the `RhemaVCL.Theme` and `RhemaVCL.Dialog` imports they were missing.
- Rhema VCL reference moved to **v0.1.2** (sample-only patch wiring the ComponentGallery toolbar; blueprint-relevant fix landed in v0.1.1).
- Headless `python scripts/validate.py fast` passes and `Blueprint.Desktop.dproj` compiled against the local Rhema VCL checkout (compiler 37.0, Release/Win32); tests, integration and visual evidence must still be re-established on a Delphi 13 host.
- All four projects now compile headlessly (compiler 37.0, Release/Win32): missing unit mappings, missing `overload;` directives, `Result` captured in anonymous methods and the Dext `UseMiddleware`/`UseServerFactory` signatures were corrected; `Blueprint.Api.Server.dproj` gained its 13 missing `DCCReference` entries. `AGENTS.md` now mandates compiling every Delphi change and reading the compiler output.
- Runtime verification on the Dext tree: core DUnitX 38/38, persistence DUnitX 6/6 and 51 integration assertions pass headlessly against a disposable Firebird database. The loopback host now assigns `OnParseAuthentication` so Indy no longer rejects `Bearer` tokens before the Dext pipeline runs.

## Earlier — complete demo (pre-Dext)

- Authenticated Horse API: login/logout/me, permission catalog, session expiry and revocation, login throttling.
- Deny-by-default RBAC for customers, users, roles, audit, technical logs and dashboard.
- Customers CRUD with ETag/If-Match (`428`/`412`), duplicate mapping (`409`), pagination, search and per-resource sort whitelists.
- Users, roles and per-user appearance preferences (theme mode and Rhema palette) with persistence.
- Business audit trail and technical logs with correlation IDs; unhandled 500s are logged as `ERROR api.unhandled`.
- Rhema VCL desktop with login, sidebar, dashboard, CRUD screens, queries, settings and About, driven by screen controllers over the API.
- Local administrator bootstrap with operator-supplied credentials (no fixed credentials).
- Versioned migrations 001–003, fictional demo seed, read-only `readers` role.
- `scripts/bootstrap-demo.ps1`, `scripts/run-demo.ps1`, `Blueprint.groupproj`.
- Real integration runner (`scripts/integration.ps1`) wired into `python scripts/validate.py full`: disposable Firebird, migrations, bootstrap, 52 live HTTP assertions and desktop launch.
- OpenAPI document, API examples, new-project guide, updated READMEs and validation ledger.

## Earlier — initial architectural foundation

- Project-scoped architecture and decision records.
- Standalone Rhema VCL v0.1.0 dependency, including its themed icon workflow.
- AI instructions, validation policy, API/use-case contracts and module scaffolding.
