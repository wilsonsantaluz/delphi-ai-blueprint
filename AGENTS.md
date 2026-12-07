# Canonical agent instructions — Delphi AI Blueprint

Use these instructions in Codex, Claude Code, GitHub Copilot and other agents. **Do not duplicate them** in other agent entry files.

## Invariants

- Target Delphi 13 Florence. Keep VCL desktop code Windows-only; keep domain/application independent of VCL, Dext, Trysil, FireDAC and OS-specific types.
- Source-of-truth layers: Domain -> Application contracts; Infrastructure implements contracts; Dext and VCL adapt external requests. Bootstrap assembles concrete dependencies.
- Customers, users, roles, audit and logs are distinct modules. A GUI form has **no** SQL, domain rules or HTTP endpoints; use a screen controller.
- Desktop calls the Dext API only. Request owns its persistence context; **never share FireDAC connections across worker threads**. Repositories do not commit; use cases/services define transaction boundaries.
- Preserve UUID external identity, optimistic concurrency and scoped authorization. Do not expose the technical Trysil rowid.
- Depend on Rhema VCL by release tag (v0.1.2 currently); never copy source files from its repository.
- Do not vendor proprietary Delphi or third-party artifacts. Record checked versions/licenses, avoid guessing unverified Dext/Trysil method signatures.

## Mandatory structure

- Dext is the sole target HTTP framework. Remove Horse from active code, dependencies, builds, generators and current documentation. Existing Horse code is migration debt. Follow the Dext migration ADR; do not introduce a compatibility facade.

- The normative implementation contract is docs/architecture/implementation-contract.md; read the relevant section before implementing a module. Folder names alone never satisfy architecture. Use typed DTOs and services; JSON only in transport/serialization/grid adapters. Follow the reference module, not legacy aggregate units.

- Feature-first rings (ADR-0005, docs/architecture/ARCHITECTURE.md): `src/<ring>/<Feature|Core>/Blueprint.<Ring>.<Feature|Core>.<Role>.pas`. `Core` is generic and never names an entity; a unit outside the registration points references at most one feature; adding a feature edits only registration points. Legacy aggregators (FEATURE-STRUCTURE, *migration debt*) may only shrink and are never templates. Every object has one documented owner (MEMORY-MANAGEMENT).

- One screen per module: TFrame or TForm with its own PAS/DFM pair and dedicated Controller.pas. All fixed visual controls are serialized in DFM; runtime creation is limited to genuinely data-driven content. Main only hosts/navigation. No aggregate Screens or Controllers units.
- Controllers own UI state, commands and API orchestration; views only bind/render and forward events. No HTTP client in views. Reuse shared DFM base frames only for common layout.
- Application: one explicit use-case class/unit per business operation (CreateCustomer, UpdateCustomer, ListCustomers, etc.), injected ports, Execute method. No cross-module Administration facade owning business operations. API handlers delegate to use cases; bootstrap wires dependencies.
- Templates and generators must produce this structure; do not bypass static checks.

## Build evidence (mandatory)

- Every change to Delphi source, `.dpr`/`.pas`, `.dfm` or `.dproj` must be compiled headlessly **before** it is reported as done. Static checks are not a substitute: `python scripts/validate.py fast` never proves that the code compiles.
- Run the compiler and read its output:
  ```
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target All -RhemaVclRoot <rhema checkout>
  ```
  `-Target All` builds the two test projects, the API and the desktop; use the
  single targets (`CoreTests`, `PersistenceTests`, `HealthApi`, `Desktop`) for a
  narrower loop.
- Treat every error, hint and warning emitted for **this repository's** code as a work item: fix it and re-run the same target until the output is clean. Hints from third-party sources (Rhema VCL, Dext, Trysil) are recorded as upstream, never "fixed" by editing the dependency.
- Missing `uses` units, undeclared type mappings, missing `overload;` directives and captured `Result` in anonymous methods are exactly the defects the compiler catches; do not hand them off.
- Every `.dproj` lists its units as `<DCCReference Include="...pas"/>` (forms also carry `<Form>`/`<FormType>`). An empty `DCCReference` list while units exist is a project-file defect, not a style choice: `DCC_UnitSearchPath` only makes compilation possible, it does not make the units visible in the IDE.
- A build target that could not run (missing dependency checkout, absent database) is reported as **not verified**, with the exact command and the blocking reason. Never say "compiles", "IDE-validated" or "production-ready" without the command output as evidence, and record the exact command and result in docs/validation.md.

## Token budget discipline

- Search filename/symbol (`rg`) before opening code; open bounded ranges. Do not dump entire DFM/large source trees to inspect patterns.
- Read only documents routed to your task. Reuse deterministic templates and generators; avoid rewriting boilerplate from scratch.
- Use `python scripts/validate.py fast` for static changes. `regression` when relevant behavior changes. `full` only for final handoff or explicitly requested release closure.
- **Never launch or automate GUI, capture screenshots, control mouse/keyboard or focus, directly or through scripts/subagents, without explicit authorization.** Visual review is manual. Full validation is headless and requires explicit authorization; visual edits never rebuild API/database.
- Never say compiled, IDE-validated or production-ready without actual host evidence; update docs/validation.md with exact command/results.

## Task routing

| Work | Read only |
|---|---|
| Where code goes / may A use B | skill `delphi-architecture`; docs/architecture/DEPENDENCY-RULES.md |
| Domain/use case | docs/architecture/implementation-contract.md (domain/application), docs/architecture/FEATURE-STRUCTURE.md, docs/use-cases/customers.md |
| New endpoint | docs/architecture/implementation-contract.md (transport), docs/api/contracts.md |
| New VCL CRUD screen | skill `delphi-vcl-mvc`; docs/standards/desktop-crud-lifecycle.md, docs/standards/desktop-design-system.md |
| Ownership/memory | docs/architecture/MEMORY-MANAGEMENT.md |
| Tests | skill `delphi-testing` |
| Review | skill `delphi-code-review`; docs/architecture/ANTI-PATTERNS.md |
| Theme/control | Rhema VCL upstream docs and source relevant to control |
| Dependency/build | docs/dependencies.md, docs/validation.md |
| Add module/feature | skill `delphi-feature-scaffolding`; docs/architecture/FEATURE-STRUCTURE.md |
| New project from blueprint | docs/guides/new-project.md |
| Demo/bootstrap/distribution | docs/getting-started.md, docs/validation.md |
| Architecture decision | docs/architecture/adr/README.md |

Prefer small coherent commits and exact evidence over sweeping unverified claims.
