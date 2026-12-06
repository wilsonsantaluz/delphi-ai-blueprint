---
name: blueprint-module
description: Add a module or VCL screen to the Delphi blueprint using the deterministic generators, then validate proportionally. Use when asked to create a new registry, module, use case or desktop screen in this repository.
---

# Add a module or screen

1. Read `AGENTS.md` (canonical invariants) and only the routed documents:
   `docs/ai/workflow.md`, `docs/standards/architecture-rules.md`; for screens also
   `docs/standards/desktop-crud-lifecycle.md` and `desktop-design-system.md`.
2. Preview, then generate — never overwrite existing files:

   ```powershell
   python scripts/new_module.py --name Suppliers --route suppliers --dry-run
   python scripts/new_module.py --name Suppliers --route suppliers
   python scripts/new_screen.py --name Suppliers --dry-run
   python scripts/new_screen.py --name Suppliers
   ```

3. Wire the change through the layers in order: domain contract, application use
   case with permission checks and transaction boundary, infrastructure
   repository + migration (next number, no COMMIT/ROLLBACK/CONNECT), API scope +
   routes + DTOs, desktop controller + screen via `Blueprint.Desktop.Api.pas`.
4. Add sort/search whitelists explicitly; never interpolate client identifiers
   into SQL.
5. Add DUnitX tests and update `docs/api/contracts.md` and `docs/api/openapi.yaml`
   when the HTTP surface changes.
6. Run `python scripts/validate.py fast`; run the relevant compiled targets only
   when behavior changed. Record real host evidence in `docs/validation.md` — do
   not claim compilation or IDE validation otherwise.
7. No screenshot loops, GUI harnesses or benchmarks unless the user explicitly
   requests visual evidence or a measurement.
