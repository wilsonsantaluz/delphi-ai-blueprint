# Dependency rules

Normative ([ADR-0005](adr/0005-feature-first-architecture.md)). A unit's
position is read from its name `Blueprint.<Ring>.<Feature|Core>.<Role>`, which
must match its folder `src/<ring>/<Feature|Core>/`.

## 1. Ring direction

| From ↓ may use → | domain | application | infrastructure | api | desktop |
|---|:-:|:-:|:-:|:-:|:-:|
| **domain** | ✔ | ✘ | ✘ | ✘ | ✘ |
| **application** | ✔ | ✔ | ✘ | ✘ | ✘ |
| **infrastructure** | ✔ | ✘ | ✔ | ✘ | ✘ |
| **api** | ✔ | ✔ | composition only¹ | ✔ | ✘ |
| **desktop** | ✘ | ✘ | ✘ | ✘ | ✔ |

¹ Only registration points (`Blueprint.Api.Server.dpr`,
`Blueprint.Api.Modules`, `Blueprint.Api.<Feature>.Module`) may name
infrastructure classes. Controllers, contracts and middleware may not.

The desktop reaches the server **only over HTTP**. It must not reference any
`Blueprint.Domain.*`, `Blueprint.Application.*`, `Blueprint.Infrastructure.*`
or `Blueprint.Api.*` unit, not even for "pure" validation rules.

## 2. Core versus features

| From | May use | Must not use |
|---|---|---|
| `<Ring>.Core.*` | `Core` of the same ring or an inner ring | any `<Feature>` unit, in any ring |
| `<Ring>.<Feature>.*` | `Core` of its ring and inner rings; the same feature in inner rings | another feature, unless listed in §4 |
| `Desktop.Shell.*` | `Desktop.Core.*` | any `Desktop.<Feature>.*` (only `Desktop.Modules` knows the features) |
| Registration points | everything they compose | — |

**Single-feature rule.** A unit that is not a registration point may reference
units of at most one feature. A unit referencing two or more features is an
aggregator, whatever its name.

**Genericity rule.** A `Core` type never has a member named after an entity
(`ShowCustomers`, `ListUsers`, `TRoleRow`). The shared behavior becomes a
generic type, and the feature supplies the specialization.

## 3. Third-party libraries per ring

| Ring | Allowed | Forbidden |
|---|---|---|
| domain, application | RTL (`System.*`) | VCL, Winapi, FireDAC, `Data.DB`, Trysil, Dext, Rhema VCL, `System.JSON` in business logic |
| infrastructure | RTL, FireDAC, Trysil, Winapi (security) | VCL, Dext, Rhema VCL |
| api | RTL, Dext, Indy (host only), `System.JSON` (transport) | VCL, FireDAC, Trysil |
| desktop | RTL, VCL, Rhema VCL, `System.Net.HttpClient`, `System.JSON` (gateways and grid mappers only) | Dext, FireDAC, Trysil, `Data.DB` connections |

## 4. Allowed cross-feature dependencies

Every entry needs a reason. Additions are reviewed. The list lives in
`scripts/architecture_rules.py` once the checker is implemented.

| From | To | Reason |
|---|---|---|
| `*.Users` | `*.Roles` (domain port only) | validate the role ids assigned to an account |
| any feature | `*.Identity` | authorization identity and permission codes |
| `*.Dashboard` | its own count port | never the repositories of other features |

## 5. Interface versus implementation `uses`

- Put a unit in the `interface` section only when its types appear in the
  public declarations; everything else goes in `implementation`.
- Never list the same unit in both sections (`E2004`).
- The direction rules apply to both sections. A forbidden dependency stays
  forbidden when it is hidden in `implementation`.

## Enforcement

`scripts/check_architecture.py` (run by `python scripts/validate.py fast`).

| Rule | Check | Status |
|---|---|---|
| R1 | ring direction (§1) on interface and implementation `uses` | planned |
| R2 | Core references no feature (§2) | planned |
| R3 | single-feature rule outside registration points (§2) | planned |
| R4 | cross-feature only through §4 | planned |
| R5 | folder ⇔ namespace | planned |
| R6 | forbidden libraries per ring (§3) | **active** for domain, application, api, desktop; infrastructure planned |
| R7 | every unit on disk is a `DCCReference` of its project | planned (guideline in AGENTS.md) |
| R8 | every frame has a DFM and a controller in the same feature | partially active (`check_dfm.py`) |
| R9 | an object created into a field without `Free`/`FreeAndNil`/Owner | planned (warning) |
| R10 | unit > 400 lines or class > 15 public methods | planned (warning) |
| — | historical aggregate unit names | **active** |

The checker must strip `//`, `{ }`, `(* *)` comments and string literals while
keeping `{$...}` directives, and it must ship with failing fixtures that prove
each rule fires. Design: audit §8.
