# Delphi AI Blueprint

**Build better Delphi applications. Spend fewer tokens.**

![Status: migration in progress](https://img.shields.io/badge/status-migration%20in%20progress-b45309) [![Delphi 13](https://img.shields.io/badge/Delphi-13%20Florence-0f766e)](https://www.embarcadero.com/products/delphi) [![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

An open-source reference application for **Delphi 13 VCL + Dext + Trysil + Firebird 5 Embedded + Rhema VCL**. It demonstrates a modular monolith with request-scoped persistence, per-operation use cases, Dext attribute controllers, per-screen desktop MVC, RBAC, audit and technical logs, versioned migrations, optimistic concurrency and token-efficient agent workflows.

**Status:** the codebase is being migrated from Horse to Dext (ADR 000) and refactored to per-module/per-screen units. The current tree passes the headless `fast` static profile; compiler, DUnitX, integration and visual validation from the pre-migration tree do not apply and must be re-established on a Delphi 13 host. See [validation evidence and limits](docs/validation.md). No definitive release has been published.

## What the demo does

- Secure login with hashed passwords, expiring/revocable sessions and login throttling. No fixed credentials: the first administrator is bootstrapped locally from operator-supplied secrets.
- Deny-by-default RBAC over customers, users, roles, audit, technical logs and dashboard; a read-only `readers` role ships in the demo seed.
- Customers CRUD from both the desktop and the API, with ETag/If-Match optimistic concurrency (`428`/`412`), duplicate detection (`409`), pagination, search and whitelisted sorting.
- Users and roles administration, append-only audit trail, technical log with correlation IDs, dashboard counters.
- Per-user theme mode and palette persisted through the API (`light`/`dark` × five Rhema palettes).
- Deterministic module/screen generators that refuse silent overwrites.

## Quick start

Prerequisites: Delphi 13, PowerShell 5.1, Python 3.9+, and a separate [Rhema VCL v0.1.2](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.2) checkout.

```powershell
powershell -NoProfile -File scripts/prepare-deps.ps1
powershell -NoProfile -File scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl
powershell -NoProfile -File scripts/bootstrap-demo.ps1   # prompts for an admin login/password
powershell -NoProfile -File scripts/run-demo.ps1
```

`bootstrap-demo.ps1` creates `build\demo\blueprint-demo.fdb`, applies the versioned migrations, inserts fictional data, and hashes the administrator password you choose. `run-demo.ps1` starts the loopback API, launches the desktop and stops the API when the desktop exits. Details: [getting started](docs/getting-started.md).

Validate:

```powershell
python scripts/validate.py fast
$env:BLUEPRINT_TEST_EXE = (Resolve-Path build\Win32\bin\Blueprint.Tests.exe)
python scripts/validate.py full
```

## Architecture

```text
Desktop VCL + Rhema VCL   (no database access)
     | HTTP/JSON, ETag/If-Match
Dext API  (attribute controllers, DTOs, middleware, correlation IDs)
     |
Application  (use cases, authorization, transaction boundaries)
     |
Domain  (entities, invariants, repository interfaces)
     ^
Infrastructure  (Trysil + FireDAC + Firebird 5 Embedded)
     ^
Bootstrap / request scope  (one connection and transaction per request)
```

Source dependencies point inward: Infrastructure implements domain contracts; Dext and VCL only adapt external requests. Repositories never commit; use cases own transaction boundaries. No FireDAC connection is shared between worker threads.

## Modules

| Module | Demonstrates |
|---|---|
| Customers | UUID identity, validation, CRUD, ETag versions, paging/search/sort |
| Users | Account lifecycle, password hashing, role assignment, self-lockout protection |
| Roles | RBAC with an explicit permission catalog, deny by default |
| Auth | Sessions, expiry/revocation, throttling, `/me`, permission catalog |
| Audit | Append-only business events with actor and correlation ID |
| Logs | Technical diagnostics separate from audit; unhandled 500s recorded |
| Dashboard | Read-only counters |
| Settings | Per-user theme mode and palette |

## Repository layout

```text
src/domain, src/application     pure Pascal contracts and use cases
src/infrastructure              Trysil/FireDAC adapters, password service
src/api                         Dext composition root, attribute controllers, scopes, DTOs
src/desktop                     Rhema VCL login, shell, per-screen PAS/DFM frames and controllers
database/migrations             checksummed, versioned schema
database/seeds                  fictional demo data only
scripts                         dependency, build, bootstrap, demo, validation
tests/delphi                    DUnitX core and Firebird persistence tests
docs                            architecture, standards, API, validation
templates, src/generated         deterministic module/screen generators
```

## Documentation

- [Getting started](docs/getting-started.md), [dependencies](docs/dependencies.md), [validation](docs/validation.md)
- [Architecture overview](docs/architecture/overview.md), [persistence](docs/architecture/persistence.md), [ADRs](docs/architecture/adr/README.md)
- [API contracts](docs/api/contracts.md), [OpenAPI](docs/api/openapi.yaml), [examples](docs/api/examples.md)
- [Desktop CRUD lifecycle](docs/standards/desktop-crud-lifecycle.md), [design system](docs/standards/desktop-design-system.md)
- [Creating a project from the blueprint](docs/guides/new-project.md), [AI workflow](docs/ai/workflow.md)

## AI-assisted development

One canonical [AGENTS.md](AGENTS.md); [CLAUDE.md](CLAUDE.md) imports it. Task-specific docs are opened only when relevant, generators are deterministic, `fast` checks are cheap, and regression/full profiles are proportional to the change. **No screenshot loops, GUI harnesses or benchmarks for a one-line UI change.**

## Limits

The API binds `127.0.0.1` only and is a demo: TLS termination, cookie/CSRF policy and external hardening are not implemented. Linux and non-Delphi-13 compilers are unverified. Firebird binaries and build artifacts are never committed. Visual/Designer acceptance remains an explicit separate gate.

## Copyright and license

Copyright (c) 2026 Wilson Luz - WS Informatica. [MIT](LICENSE). Rhema VCL and all third-party dependencies are maintained separately under their respective licenses.
