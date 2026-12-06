# Delphi AI Blueprint

**Build better Delphi applications. Spend fewer tokens.**

![Status: architecture preview](https://img.shields.io/badge/status-architecture%20preview-64748b) [![Delphi 13](https://img.shields.io/badge/Delphi-13%20Florence-0f766e)](https://www.embarcadero.com/products/delphi) [![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

An open-source, production-oriented **Delphi 13 VCL + Horse + Trysil + Firebird Embedded** reference architecture. It demonstrates a modular monolith, dependency boundaries, request-scoped persistence, use cases, controllers, desktop MVC, RBAC, audit logs, migrations and token-efficient development workflows.

**Status:** architecture preview with verified Delphi 13 Release/Win32 builds: 20 core tests, 6 real Firebird persistence tests, health-only Horse API and existing desktop shell. Five disposable migration scenarios also pass. Authenticated REST CRUD, users/RBAC and the Customers desktop screen are unfinished; see exact [validation evidence and gaps](docs/validation.md). Do not treat the scaffold as a production-ready ERP.

## Ecosystem

- [Rhema VCL v0.1.0](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0): independent, MIT-licensed Delphi VCL component library. **Use it as an external dependency; do not copy its sources.**
- **Delphi AI Blueprint**: architectural conventions, executable module examples and development tooling.
- Your application: customize domain, screens, integrations and deployment.

## Reference architecture

```text
Desktop VCL + Rhema VCL
     | HTTP/JSON
Horse API (routes, DTOs, middleware)
     | 
Application (use cases / authorization / transactions)
     |
Domain (entities, repository interfaces, invariants)
     ^
Infrastructure (Trysil + FireDAC + Firebird 5 Embedded)
     ^
Bootstrap (composition root + request scope)
```

The direction of *source dependencies* is inward. Infrastructure implements domain contracts. The server alone accesses the database; the desktop does **not** open a local database connection.

## Modules

| Module | Demonstrates |
|---|---|
| Customers | UUID identity, validation, CRUD, versioned updates |
| Users | User account lifecycle; authentication integration contract |
| Roles | RBAC and permission decisions |
| Audit | Append-only business action records |
| Logs | Structured technical diagnostics, separate from audit |
| Dashboard | Read-only summaries and Rhema VCL presentation |

## Local setup

1. Install **Delphi 13 Florence** and FireDAC; obtain [Rhema VCL v0.1.0](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0) and follow its own installation guide.
2. Obtain **Horse**, **Trysil** and **Firebird 5 Embedded** using the lock/verification instructions in [dependencies](docs/dependencies.md). Do not silently substitute a later API or incompatible binary.
3. Review [architecture](docs/architecture/overview.md), [first run](docs/getting-started.md) and [validation](docs/validation.md).
4. Run low-cost checks with `python scripts/validate.py fast`; create an example module via `python scripts/new_module.py --name Suppliers --route suppliers`.
5. On a Delphi host, compile domain and application tests first, then integrate the documented API and desktop adapters.

The pure Pascal core is separate from Infrastructure. The Customers adapter has real FireDAC/Trysil tests with transactional audit and optimistic version checks. The server currently exposes only loopback `/health`; the desktop currently provides a shell. Neither exposes a complete business workflow yet.

## AI-assisted development

One canonical [AGENTS.md](AGENTS.md), minimal [CLAUDE.md](CLAUDE.md) importing it, task-specific documents, deterministic generators, inexpensive static checks and proportional test profiles. **No full GUI, benchmarks or installer tests for a one-line UI change.**

Read [AI workflow](docs/ai/workflow.md), [architecture rules](docs/standards/architecture-rules.md) and [CRUD lifecycle](docs/standards/desktop-crud-lifecycle.md). Contribute improvements via issues and pull requests.

## Copyright and license

Copyright (c) 2026 Wilson Luz - WS Informatica. [MIT](LICENSE). Rhema VCL and all third-party dependencies are maintained separately under their respective licenses.
