# Architecture guardrails

1. `Domain`: entities, value objects, domain exceptions, repository ports. No VCL, FireDAC, Dext, SQL or global connection.
2. `Application`: use cases, request/response models, transaction port, access-control port. No HTTP response or GUI message boxes.
3. `Infrastructure`: FireDAC/Trysil repositories, migration runner, security and logging implementations. Never import desktop forms.
4. `Api`: Dext attribute controllers, typed DTOs, middleware and route registration. No SQL or repository construction.
5. `Desktop`: VCL forms + Rhema controls. UI state is delegated to a controller; no domain mutation in event handlers.
6. `Bootstrap`: concrete object ownership, service registration and request scopes. No business rules.
7. Prefer interfaces at meaningful boundaries; do not add an interface for a private pure function.
8. Prefer composition and purposeful generic repositories over deep visual inheritance. Do not make a framework with no use case.
9. All public API errors include request_id; never expose exception stack traces or secret values to end users.
10. New migrations are additive/versioned; never edit a migration already shipped.

11. Each business operation has a dedicated Application use-case class and unit with Execute and injected ports. Shared policies are separate; no cross-module administration god class.
12. Each desktop screen has its own PAS/DFM and controller unit. Views render and forward events; controllers own interaction and API orchestration. Main is a navigation host only.
13. Every `.dproj` declares the `<ProjectVersion>` written by the installed Delphi IDE (Delphi 13 Florence: `20.4`) and keeps the native `ProjectExtensions`/`BorlandProject` personality block. A hand-written or downgraded project file makes the IDE access-violate in `Xml.XMLIniFile.FindXmlNodeOrAdd` while saving the project during Compile All. Change project files by opening and saving them in the IDE, never by hand-editing version or personality nodes.
