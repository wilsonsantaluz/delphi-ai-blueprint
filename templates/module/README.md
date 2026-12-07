# Deterministic module template

Use `python scripts/new_module.py --name Suppliers --route suppliers` to generate a bounded starter under `src/generated/Suppliers`. No AI-written boilerplate is necessary. The generator is deliberately small; it does not claim full CRUD implementation, Delphi project registration, or IDE validation.

Generated contracts: Domain entity, repository port, Application use case interface, Desktop screen controller interface, proposed API route list, test checklist. Review and complete each TODO against your domain requirements.

The output still follows the legacy flat layout and depends on `Blueprint.Domain.Management`. Until the feature generator is rewritten (ADR-0005), place each file according to `docs/architecture/FEATURE-STRUCTURE.md` and follow the `delphi-feature-scaffolding` skill.
