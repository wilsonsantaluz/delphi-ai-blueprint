# Architecture

Entry point for structural decisions. Decision record:
[ADR-0005](adr/0005-feature-first-architecture.md). Read only the document
routed to your task:

| Question | Document |
|---|---|
| May unit A use unit B? | [DEPENDENCY-RULES](DEPENDENCY-RULES.md) |
| Where does a new file go? What does a feature contain? | [FEATURE-STRUCTURE](FEATURE-STRUCTURE.md) |
| How is it named? | [NAMING-CONVENTIONS](NAMING-CONVENTIONS.md) |
| Who frees this object? | [MEMORY-MANAGEMENT](MEMORY-MANAGEMENT.md) |
| Is this design a known mistake? | [ANTI-PATTERNS](ANTI-PATTERNS.md) |
| What must each layer implement (domain, transport, desktop)? | [implementation-contract](implementation-contract.md) |
| Deployment, data model, request lifetime | [overview](overview.md), [persistence](persistence.md) |

## Style

Clean Architecture rings, organized by feature inside each ring, with MVC in
the VCL desktop. Delphi 13 Florence, Win32. A modular monolith: one API
process and one desktop executable that talks to it over HTTP only.

## The three ideas

1. **Rings first, features second.** The first folder level is the ring
   (`domain`, `application`, `infrastructure`, `api`, `desktop`); inside each
   ring there is one folder per feature and one `Core` folder. The desktop
   never compiles server code.
2. **Core is generic.** `Core` holds infrastructure shared by all features and
   never names a concrete entity. When shared code needs to know an entity, it
   becomes a generic type in Core plus a specialization in the feature.
3. **Registration points are the only shared files a feature edits.** A new
   feature adds its own files and one line in each registration point. Any
   other shared file that must change per feature is an aggregator and a defect.

```
  desktop ──HTTP/JSON──▶ api ──▶ application ──▶ domain ◀── infrastructure
     │                    │                                     ▲
     └─ Core + features   └─ composition (registration) ────────┘
```

Each arrow is a compile-time dependency except the HTTP one. Rings, Core,
features and the full matrix: [DEPENDENCY-RULES](DEPENDENCY-RULES.md).

## Registration points

The complete list. Anything else that changes per feature violates
ADR-0005.

| Registration point | Registers |
|---|---|
| `src/api/Blueprint.Api.Server.dpr` + `.dproj` | feature units (`uses`, `DCCReference`) |
| `src/api/Blueprint.Api.Modules.pas` | the per-request composition (persistence, diagnostic log, authentication); not edited per feature |
| `src/api/<Feature>/Blueprint.Api.<Feature>.Module.pas` | the feature's own use-case composition |
| `src/desktop/Blueprint.Desktop.dpr` + `.dproj` | feature units |
| `src/desktop/Blueprint.Desktop.Modules.pas` *(planned)* | one `Register` call per screen |
| `src/desktop/Shell/Blueprint.Desktop.Shell.Main.dfm` | one menu button per screen (`HelpKeyword` = screen id) |
| `src/domain/Identity/Blueprint.Domain.Identity.Permissions.pas` *(planned)* | the feature's permission codes |
| `database/migrations` | the feature's next numbered migration (`NNN_name.sql`) |

## Current state

The tree is mid-migration. Dependency direction is already correct; the
concentration problems are listed with their target in
[FEATURE-STRUCTURE — migration debt](FEATURE-STRUCTURE.md#migration-debt).
Rules:

- New code follows the target structure.
- Legacy aggregate units may only **shrink**. While a planned registration
  point does not exist yet, the unavoidable edit goes into the legacy unit
  named in the migration table, and the change says so.
- Do not copy a legacy unit as a template.

Refactoring runs in phases (audit §5), each compiled, tested and integrated,
and each authorized by the owner.

## Enforcement

`python scripts/validate.py fast` runs `scripts/check_architecture.py`. Today
it only rejects forbidden libraries per ring and the historical aggregate unit
names. Rules R1–R10 of [DEPENDENCY-RULES](DEPENDENCY-RULES.md#enforcement) are
planned. Until each rule is automated, it is enforced in review with the
`delphi-code-review` skill. A passing static check is never proof of
compilation: see *Build evidence* in [AGENTS.md](../../AGENTS.md).
