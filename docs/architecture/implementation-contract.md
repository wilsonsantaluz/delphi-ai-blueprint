# Normative implementation contract

Delphi 13; modular monolith; Dext, Trysil, Firebird and Rhema remain adapters. This contract governs implementation, not merely directory names. Existing violations are migration debt, not examples to copy. Structure, dependency, naming and ownership rules: [ARCHITECTURE](ARCHITECTURE.md) (ADR-0005).

## Domain and application
- Each aggregate has its own typed Object Pascal class, identity and behavior; protect invariants through methods. Value objects where meaningful. No ORM/HTTP/JSON/VCL dependency.
- Separate persistence POCO from rich domain behavior where mapping or business complexity warrants it. Do not expose mutable persistence state through the domain API. Simple CRUD need not duplicate identical models without reason.
- Each business operation has its own use-case class/unit, Execute with typed input/output, constructor-injected ports. Separate commands and queries logically, without mandatory mediator/event bus.
- Repository interfaces belong to inner layers; typed generic base only for genuinely common operations, specialized contracts for aggregate queries. Infrastructure implements them using Trysil. Use case owns Unit of Work commit/rollback, including audit; no repository commits. Scope per request, no shared connections.
- DTOs are plain typed classes/records, distinct from persistence and domain when boundaries differ. Explicit input/output contracts prevent overposting and secret leakage. Map explicitly; no JSON or string dictionaries in business logic.

## Composition and ownership
- Composition root/factories construct concrete implementations and inject interfaces through constructors. No service locator or global mutable dependencies. Factories only where creation/lifetime requires them; no interface for every trivial class.
- Document ownership of returned objects and collections. Use try/finally for owned objects, reference counting for interface services, VCL ownership for components. Avoid cycles and mixed ownership. Test disposal and rollback.
- Pascal style: T/I/F/A prefixes, meaningful names, one statement per line, conventional begin/end indentation, explicit visibility, small cohesive units.

## Transport
- Dext attribute-based controllers per module, constructor DI, typed model binding and IResult. Use native serialization and validation; no custom JSON binder unless a verified gap requires one. Keep Dext attributes in transport contracts/adapters, never domain.
- Verify Dext serializer round trips for ISO 8601 dates/time zones, nulls, lists, enums, Unicode, malformed JSON, unknown fields and secret exclusion; test pt-BR/en-US locale independence. Define decimal/money precision and explicit wire names.
- Desktop transport is shared HTTP infrastructure plus typed service interfaces per module. Centralize auth, errors and serialization. No raw JSON in controllers/views. Grid JSON conversion uses one **generic** binder in `Desktop.Core.Grid`; each feature supplies its own row mapper. No Core unit names an entity.
- Preserve HTTP contracts, ETag/If-Match, RBAC and correlation; document any intentional incompatibility. Generate OpenAPI from Dext controller metadata and expose native Swagger UI; verify schemas and security declarations against actual routes.

## Desktop passive view
- Each screen has its own TFrame/TForm PAS/DFM and controller unit. Fixed controls, layout, icons and events serialized in DFM. Runtime creation only for genuinely dynamic content. Shared base frame allowed for common layout, not a central screen factory containing layouts.
- View exposes typed input/render operations and forwards events. Controller owns browse/edit state, commands, validation feedback, selection, paging and typed service calls. No HTTP client, JSON, SQL or business rules in view.
- Main is navigation/hosting only; module factories wire view/controller/service. Explicit lifetime, no reference cycles. Grid fills browse area; editor hidden until New/Edit; Save/Cancel return to browse. Rhema components and icons, no ActionList.
- Unit-test controller using fake view/service without creating a VCL window.

## Acceptance
- Reference Customers module must compile end to end and demonstrate real domain, use cases, repository, UoW, factory, typed transport and passive DFM view before other modules or generators are accepted.
- Migrate users, roles, authentication, audit, logs, dashboard and settings to the same boundaries; remove aggregate Screens/Controllers/Administration implementations. Preserve existing behavior and contracts.
- Generators produce working code following the reference, not empty folders or TODO stubs. Static lint must reject known aggregate units, missing DFM/controller pairs and runtime fixed-layout construction. Treat lint as a guardrail, not proof of semantics.
- No GUI automation or launch during validation; human visual review only. Focused noninteractive tests; full only on explicit approval.
