# Changelog

## Unreleased — complete demo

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
