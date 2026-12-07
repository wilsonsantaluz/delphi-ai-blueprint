# ADR-0005 — Feature-first rings, generic Core, explicit registration

Status: **accepted for documentation and new code**. Implementation of the
refactoring phases requires the owner's authorization, phase by phase.
Evidence and measurements: [audit 2026-12](../audit-2026-12-feature-architecture.md).

## Context

Dependency direction is clean (0 inverted edges measured), but six units grow
with every new entity: `Blueprint.Domain.Management`, `Blueprint.Api.Scope`,
`Blueprint.Api.Contracts`, `Blueprint.Infrastructure.Management`,
`Blueprint.Desktop.Api` and `Blueprint.Desktop.Grid.Adapter`, plus the
`case` tables in `Blueprint.Desktop.Main`/`Navigation`. Adding one CRUD feature
edits 11 shared files. The former contract rule "grid JSON conversion belongs
to one adapter" produced one of those aggregators.

## Decision

1. Clean Architecture rings stay the first folder level (`domain`,
   `application`, `infrastructure`, `api`, `desktop`), because two executables
   must stay physically separated.
2. Inside each ring: one folder per feature plus a `Core` folder. Folder equals
   namespace: `src/<ring>/<Feature>/Blueprint.<Ring>.<Feature>.<Role>.pas`.
3. `Core` is generic and never names a concrete feature. Specialization lives in
   the feature (`TGridBinder<T>` in Core, `TCustomerGridMapper` in Customers).
4. Adding a feature edits **registration points only**, one line each.
5. VCL presentation is MVC: PAS/DFM view, controller, per-feature gateway; fixed
   layout stays in the DFM, including grid columns and menu buttons.
6. Dext remains an API-only dependency (ADR-000). Its concepts (feature slices,
   one registration method per module, explicit lifetimes) are adopted; its
   desktop/UI packages are not.

Normative detail: [ARCHITECTURE](../ARCHITECTURE.md),
[DEPENDENCY-RULES](../DEPENDENCY-RULES.md),
[FEATURE-STRUCTURE](../FEATURE-STRUCTURE.md),
[NAMING-CONVENTIONS](../NAMING-CONVENTIONS.md),
[MEMORY-MANAGEMENT](../MEMORY-MANAGEMENT.md),
[ANTI-PATTERNS](../ANTI-PATTERNS.md).

## Consequences

- Existing aggregate units are **migration debt** listed in FEATURE-STRUCTURE;
  they are not examples to copy and may only shrink.
- The architecture checker becomes a dependency-graph check (rules R1–R10);
  until it is implemented, the rules are enforced by review.
- Ownership defects found by the audit (leaked screen controllers, API client
  freed before forms) are fixed first, before any file is moved.
- Open verifications before relying on them: Dext controller lifetime, Dext
  serialization of generic records, Dext scoped DI with the loopback host,
  designer editing of `TRhemDataGrid` columns, the DUnitX leak monitor in use.
