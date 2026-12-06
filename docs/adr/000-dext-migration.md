# Decision: replace Horse with Dext

Accepted target architecture; implementation pending. Owner authorized complete refactoring of Delphi AI Blueprint only.

Use Dext Web, DI, typed binding, serialization, native OpenAPI and typed HTTP client where supported by the pinned version. Prefer attribute-based controllers over route lambdas for business modules. Verify actual APIs against https://github.com/dotpas/dext and examples at https://github.com/dotpas/book-dext-web. Pin a verified release/commit and license; compile with Delphi 13 before claiming support.

Retain Trysil, Firebird Embedded, Rhema VCL and DUnitX; no ORM migration authorized. Register scoped persistence and use cases through composition root; no framework dependencies in domain/application. Preserve explicit authorization, session revocation, optimistic concurrency, audit, transactions and existing REST behavior. Do not expose ORM entities via automatic DataApi.

Refactor all modules, not just Customers: per-operation use cases, typed DTOs/services, passive PAS/DFM views and per-screen controllers. Remove aggregate Screens/Controllers/Administration and raw JSON from views. Replace Horse dependencies, source, scripts, project files, templates and active documentation. Historical validation records remain historical, not evidence for Dext.

Update deterministic generators and static guardrails to reject Horse imports, aggregate units and missing DFM/controller pairs. Verify locale-independent wire contracts, ownership, scoped disposal and actual Swagger. No GUI launch or automation. Focused noninteractive tests only; full requires owner authorization. No release or merge without approval. No changes to other repositories.
