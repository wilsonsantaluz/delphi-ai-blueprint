# Delphi AI Blueprint

**Build better Delphi applications. Spend fewer tokens.**

![Status: reference implementation](https://img.shields.io/badge/status-reference%20implementation-0f766e) [![Delphi 13](https://img.shields.io/badge/Delphi-13%20Florence-0f766e)](https://www.embarcadero.com/products/delphi) [![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

An open-source reference application for **Delphi 13 VCL + Dext + Trysil + Firebird 5 Embedded + Rhema VCL**. It demonstrates a modular monolith with request-scoped persistence, per-operation use cases, Dext attribute controllers, per-screen desktop MVC, RBAC, audit and technical logs, versioned migrations, optimistic concurrency and token-efficient agent workflows.

**Status:** the Dext migration and feature-first refactor have been merged into `main`. The [validation ledger](docs/validation.md) records successful Delphi 13 builds, DUnitX suites, live HTTP integration and static architecture checks after the refactor. Visual and IDE/designer acceptance remain incomplete. No definitive release has been published.

The blueprint treats software architecture as a context-engineering tool: isolate changes, generate repetitive code deterministically, and enforce boundaries mechanically instead of relying on an AI agent to remember every rule.

## What the demo does

- Login with hashed passwords, expiring/revocable sessions and login throttling. The standard bootstrap accepts operator-supplied administrator credentials; the separate local test deployment uses demo credentials.
- Deny-by-default RBAC over customers, users, roles, audit, technical logs and dashboard; a read-only `readers` role ships in the demo seed.
- Customers CRUD from both the desktop and the API, with ETag/If-Match optimistic concurrency (`428`/`412`), duplicate detection (`409`), pagination, search and whitelisted sorting.
- Users and roles administration, append-only audit trail, technical log with correlation IDs, dashboard counters.
- Per-user theme mode and palette persisted through the API (`light`/`dark` × five Rhema palettes).
- A deterministic feature generator based on the Customers reference slice.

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
Infrastructure  (Trysil connection provider + FireDAC repositories + Firebird 5 Embedded)
     ^
Bootstrap / request scope  (one connection and transaction per request)
```

Source dependencies point inward: Infrastructure implements domain contracts; Dext and VCL only adapt external requests. Repositories never commit; use cases own transaction boundaries. No FireDAC connection is shared between worker threads.

### Feature-first organization

Clean Architecture rings are the first folder level; features are the second. Each ring has an entity-agnostic `Core`. Concrete repositories, use cases, API contracts and desktop gateways/controllers live in their respective features. Explicit registration points connect modules; the desktop shell does not own feature logic.

```mermaid
flowchart LR
    Desktop["VCL desktop: Core + features"] -->|HTTP / JSON| API["Dext API"]
    API --> Application["Application use cases"]
    Application --> Domain["Domain contracts"]
    Infrastructure["Infrastructure adapters"] --> Domain
    Composition["Composition / request scope"] --> API
    Composition --> Infrastructure
```

The refactor removed shared domain, API-client and grid aggregators. Typed gateways enable controller tests without a live HTTP server; generic grid and paging components keep entity-specific behavior out of Core. Trysil supplies connections rather than entity mapping (ADR-0006); repositories use FireDAC SQL.

See [ADR-0005](docs/architecture/adr/0005-feature-first-architecture.md), [architecture rules](docs/architecture/DEPENDENCY-RULES.md) and [the original audit](docs/architecture/audit-2026-12-feature-architecture.md).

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
tests/delphi                    DUnitX core, API, desktop and persistence tests
docs                            architecture, standards, API, validation
scripts/new_feature.py          deterministic feature scaffolding
```

## Documentation

- [Getting started](docs/getting-started.md), [dependencies](docs/dependencies.md), [validation](docs/validation.md)
- [Architecture overview](docs/architecture/overview.md), [persistence](docs/architecture/persistence.md), [ADRs](docs/architecture/adr/README.md)
- [API contracts](docs/api/contracts.md), [OpenAPI](docs/api/openapi.yaml), [examples](docs/api/examples.md)
- [Desktop CRUD lifecycle](docs/standards/desktop-crud-lifecycle.md), [design system](docs/standards/desktop-design-system.md)
- [Creating a project from the blueprint](docs/guides/new-project.md), [AI workflow](docs/ai/workflow.md)

## AI-assisted development

One canonical [AGENTS.md](AGENTS.md); [CLAUDE.md](CLAUDE.md) imports it. The same contract is intended for Claude Code, Codex, GitHub Copilot and other coding agents.

- **Context routing:** search for symbols first, read bounded source ranges and load only task-specific documentation.
- **Specialized skills:** architecture, feature scaffolding, VCL MVC, code review and testing.
- **Deterministic scaffolding:** reuse the Customers reference slice instead of regenerating boilerplate with an LLM.
- **Executable governance:** the architecture checker analyzes Pascal dependencies and enforces configured rules; static checks do not replace compilation.
- **Proportional validation:** focused builds and tests for changes, full validation at release closure. No unauthorized GUI automation or screenshot loops.

### Generate a feature

```powershell
python scripts/new_feature.py --name Supplier --plural Suppliers --dry-run
python scripts/new_feature.py --name Supplier --plural Suppliers
```

The generator creates the feature slice, migration and tests, updates registration points and synchronizes project unit lists. Adapt the generated fields and business rules, then compile and run the relevant tests.

### Documented engineering evidence

| Evidence | Recorded result |
|---|---:|
| Delphi projects compiled | 6 |
| DUnitX tests, joint execution on 2026-12-07 | 74 passed |
| Per-test leaks in that execution | 0 detected |
| Live HTTP integration assertions | 51 passed |
| Later focused desktop suite | 24 passed |
| Static validation | FAST PASS |

A generated Suppliers feature was also compiled and tested in a disposable worktree. See the [validation ledger](docs/validation.md) for commands, dates and limitations.

The original audit identified 11 shared files requiring edits for a new CRUD. The architectural target is zero such aggregator edits outside explicit registration points. Reduced context and token consumption are expected benefits, not measured savings; no percentage is claimed without a reproducible comparison.

## Limits

The API binds `127.0.0.1` only and is a demo: TLS termination, cookie/CSRF policy and external hardening are not implemented. The local test deployment uses demo credentials and the current password policy accepts any non-empty password up to 128 characters; neither is suitable for production without hardening. Linux and non-Delphi-13 compilers are unverified. Firebird binaries and build artifacts are never committed. Visual/Designer acceptance remains an explicit separate gate.

## Copyright and license

Copyright (c) 2026 Wilson Luz - WS Informatica. [MIT](LICENSE). Rhema VCL and all third-party dependencies are maintained separately under their respective licenses.
