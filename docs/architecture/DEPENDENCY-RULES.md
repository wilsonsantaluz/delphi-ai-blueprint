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
`scripts/architecture_rules.py` (`ALLOWED_CROSS_FEATURE`).

| From | To | Reason |
|---|---|---|
| `*.Users` | `*.Roles` (domain port only) | validate the role ids assigned to an account |
| any feature | `*.Identity` | authorization identity and permission codes |
| `*.Identity` | `*.Users` | login verifies the credentials of a user account |
| `*.Bootstrap` | `*.Users`, `*.Roles` | the first administrator is a user with the admin role |
| `*.Dashboard` | its own count port | never the repositories of other features |

## 5. Interface versus implementation `uses`

- Put a unit in the `interface` section only when its types appear in the
  public declarations; everything else goes in `implementation`.
- Never list the same unit in both sections (`E2004`).
- The direction rules apply to both sections. A forbidden dependency stays
  forbidden when it is hidden in `implementation`.

## Enforcement

`scripts/check_architecture.py` builds the unit graph from the `uses` clauses
(comments and string literals stripped, `{$...}` kept) and is run by
`python scripts/validate.py fast`. Rule modes and every exception live in
`scripts/architecture_rules.py`; `--strict` enforces every rule. Fixtures in
`tests/architecture/fixtures` prove each rule fires and that comments/strings
never do (`scripts/test_check_architecture.py`).

| Rule | Check | Mode |
|---|---|---|
| R1 | ring direction (§1) on interface and implementation `uses` | report → enforce in phase 6 |
| R2 | Core references no feature and declares no entity-named type (§2) | report → enforce |
| R3 | single-feature rule outside registration points, by `uses` **and** declared entity types (§2) | report → enforce |
| R4 | cross-feature only through §4 | report → enforce |
| R5 | folder ⇔ namespace | report → enforce |
| R6 | forbidden libraries per ring (§3), all five rings | **enforce** |
| R7 | every unit on disk is a `DCCReference` of a project | report → enforce |
| R8 | every concrete frame has a DFM and a controller in its feature | report → enforce |
| R9 | object created into a field and never freed (no owner, no interface pin) | report (heuristic) |
| R10 | unit > 400 lines or class > 15 public methods | report (warning only, never the sole criterion) |
| R11 | unit dependency cycles | report → enforce |
| R12 | desktop controllers using transport, API controllers using infrastructure | report → enforce |
| AGG | historical aggregate unit names | **enforce** |

`scripts/check_dfm.py` additionally rejects form-only properties in frame DFMs.
