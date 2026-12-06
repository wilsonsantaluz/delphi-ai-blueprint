# Canonical agent instructions — Delphi AI Blueprint

Use these instructions in Codex, Claude Code, GitHub Copilot and other agents. **Do not duplicate them** in other agent entry files.

## Invariants

- Target Delphi 13 Florence. Keep VCL desktop code Windows-only; keep domain/application independent of VCL, Horse, Trysil, FireDAC and OS-specific types.
- Source-of-truth layers: Domain -> Application contracts; Infrastructure implements contracts; Horse and VCL adapt external requests. Bootstrap assembles concrete dependencies.
- Customers, users, roles, audit and logs are distinct modules. A GUI form has **no** SQL, domain rules or HTTP endpoints; use a screen controller.
- Desktop calls the Horse API only. Request owns its persistence context; **never share FireDAC connections across worker threads**. Repositories do not commit; use cases/services define transaction boundaries.
- Preserve UUID external identity, optimistic concurrency and scoped authorization. Do not expose the technical Trysil rowid.
- Depend on Rhema VCL by release tag (v0.1.0 currently); never copy source files from its repository.
- Do not vendor proprietary Delphi or third-party artifacts. Record checked versions/licenses, avoid guessing unverified Horse/Trysil method signatures.

## Token budget discipline

- Search filename/symbol (`rg`) before opening code; open bounded ranges. Do not dump entire DFM/large source trees to inspect patterns.
- Read only documents routed to your task. Reuse deterministic templates and generators; avoid rewriting boilerplate from scratch.
- Use `python scripts/validate.py fast` for static changes. `regression` when relevant behavior changes. `full` only for final handoff or explicitly requested release closure.
- **No iterative screenshot loops, unrequested benchmarks, Python GUI harnesses or rebuilding the API for purely visual edits.** Visual evidence is an explicit, separate final gate.
- Never say compiled, IDE-validated or production-ready without actual host evidence; update docs/validation.md with exact command/results.

## Task routing

| Work | Read only |
|---|---|
| Domain/use case | docs/architecture/overview.md, docs/standards/architecture-rules.md, docs/use-cases/customers.md |
| New endpoint | docs/api/contracts.md, docs/architecture/persistence.md |
| New VCL CRUD screen | docs/standards/desktop-crud-lifecycle.md, docs/standards/desktop-design-system.md |
| Theme/control | Rhema VCL upstream docs and source relevant to control |
| Dependency/build | docs/dependencies.md, docs/validation.md |
| Add module | docs/ai/workflow.md, templates/module/README.md |
| New project from blueprint | docs/guides/new-project.md |
| Demo/bootstrap/distribution | docs/getting-started.md, docs/validation.md |
| Architecture decision | docs/adr/README.md |

Prefer small coherent commits and exact evidence over sweeping unverified claims.
