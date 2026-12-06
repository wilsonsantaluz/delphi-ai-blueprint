# Project initialization

This repository is an educational, reusable reference rather than the RhemAlice Food application. We intentionally carry over **principles** (modular monolith, request-scoped persistence, Firebird, Trysil, MVC screens, proportionate validation), not any proprietary restaurant/fiscal/product data.

## Work products

1. Independent core domain and application examples.
2. Dependency adapters: Horse, Trysil/FireDAC, embedded Firebird, Rhema VCL.
3. A complete Customers reference CRUD, then Users, Roles, Audit and Logs.
4. Deterministic code generation and architecture/DFM checks.
5. DUnitX tests and Windows IDE integration evidence.

## Release gates

- Delphi 13 Win32 build and tests.
- Real Horse HTTP integration with temp Firebird database and authorization tests.
- Rhema VCL GUI Designer/DFM/runtime check.
- No false positive `full` validation on a machine without compiler/dependencies.

Decisions and test omissions are tracked in docs/validation.md. Preserve the existing public Rhema VCL and RhemAlice Food repositories untouched.
