# Architecture guardrails

Layer, feature, dependency, naming and ownership rules live in
[docs/architecture/ARCHITECTURE.md](../architecture/ARCHITECTURE.md) and the
documents it routes to; per-layer implementation rules in the
[implementation contract](../architecture/implementation-contract.md). This
page keeps only the guardrails those documents do not cover.

1. All public API errors include `request_id`; never expose exception stack
   traces or secret values to end users.
2. New migrations are additive and versioned; never edit a migration that
   has already shipped.
3. Every `.dproj` declares the `<ProjectVersion>` written by the installed
   Delphi IDE (Delphi 13 Florence: `20.4`) and keeps the native
   `ProjectExtensions`/`BorlandProject` personality block. A hand-written or
   downgraded project file makes the IDE access-violate in
   `Xml.XMLIniFile.FindXmlNodeOrAdd` while saving the project during Compile
   All. Change version or personality nodes by opening and saving the project
   in the IDE, never by hand.
4. Prefer composition over deep visual inheritance; do not build a framework
   with no use case ([ANTI-PATTERNS](../architecture/ANTI-PATTERNS.md) AP-20).
