# Getting started

This repository targets a **working Windows demo**, not a scaffold: the Dext API
and the Rhema VCL desktop are built from these sources; a disposable Firebird 5
database is created and migrated automatically, and the validation profiles are
headless. The Dext migration is in progress — see [validation](validation.md) for
the exact evidence currently recorded. Compilation is claimed only from host
evidence.

## Prerequisites

- Delphi 13 Florence, Release/Win32 configuration.
- Windows PowerShell 5.1 (used by the scripts) and Python 3.9+.
- A separate checkout of [Rhema VCL v0.1.2](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.2).
  It is consumed as an external dependency; never copy its sources here.
- Git and network access for the pinned Dext/Trysil/Firebird download.

## 1. Prepare pinned dependencies

```powershell
powershell -NoProfile -File scripts/prepare-deps.ps1
```

This fetches the exact Dext v1.0.1 and Trysil v2.1.0 commits and the Firebird
5.0.4 x86 runtime, verifying checksums. Everything lands in ignored `build/`
directories. See [dependencies](dependencies.md).

## 2. Build

```powershell
powershell -NoProfile -File scripts/build.ps1 -Target CoreTests -Run
powershell -NoProfile -File scripts/build.ps1 -Target PersistenceTests
powershell -NoProfile -File scripts/build.ps1 -Target HealthApi
powershell -NoProfile -File scripts/build.ps1 -Target Desktop -RhemaVclRoot C:\Work\rhema-vcl
```

Outputs go to `build\Win32\bin`. From the Delphi IDE, open the provided
`Blueprint.groupproj`, which groups the test, persistence, API and desktop
projects. (The project group is provided as a convenience; only compiler and
runtime evidence is recorded in [validation](validation.md).)

## 3. Create the demo database and administrator

```powershell
powershell -NoProfile -File scripts/bootstrap-demo.ps1
```

The script:

1. creates `build\demo\blueprint-demo.fdb` if absent and applies every versioned
   migration with checksum verification (idempotent on later runs);
2. inserts fictional customers and a read-only `readers` role — no real data;
3. prompts for an administrator login and a password twice, then runs the local `--bootstrap` command. There are **no fixed
   credentials** in the repository; the password is hashed and the environment
   variable is cleared immediately.

Pass `-AdminLogin name` to skip the login prompt. `-NoSeed` skips fictional data.

## 4. Run the demo

```powershell
powershell -NoProfile -File scripts/run-demo.ps1
```

The launcher starts the API on `http://127.0.0.1:8095` (loopback only), waits
for `/health`, sets `BLUEPRINT_API_URL`, starts the desktop, and stops the API
when the desktop exits. API logs are written to `build\demo\api.*.log` and the
database path is printed if startup fails.

Sign in with the administrator you created. Explore the dashboard, Customers,
Users, Roles, Audit, Technical logs, Settings (theme/palette, persisted per
user) and About. The desktop only talks to the API; it never opens Firebird.

### Local test deployment (test / test)

```powershell
iniciar.cmd
```

Builds, deploys to `build\deploy` and starts API and desktop. It finds Rhema VCL
through `RHEMA_VCL_ROOT` or a sibling `rhema-vcl` folder. It creates the
executables, Firebird and a seeded database, with an administrator `test`, password `test`. `-SkipBuild`
reuses compiled executables; `-Reset` recreates the database. **Local testing
only:** never use these credentials with real data.

## 5. Validate

```powershell
$env:BLUEPRINT_TEST_EXE = (Resolve-Path build\Win32\bin\Blueprint.Tests.exe)
python scripts/validate.py full
```

- `fast` — static source, boundary, DFM, icon and generator checks.
- `regression` — `fast` plus DUnitX.
- `full` — `regression` plus `scripts/integration.ps1`: disposable Firebird,
  migrations, bootstrap and live HTTP assertions. The integration script never
  launches the desktop; visual review is manual by project policy.

Profiles fail with **NOT VERIFIED** when a required artifact or runtime is
missing; they never silently pass.

## 6. Use the API directly

See [API contracts](api/contracts.md), the [OpenAPI document](api/openapi.yaml)
and [usage examples](api/examples.md).

## Feature generator

```powershell
python scripts/new_feature.py --name Supplier --plural Suppliers --dry-run
python scripts/new_feature.py --name Supplier --plural Suppliers
```

It creates a complete CRUD feature by copying the Customers slice, adds the
next migration and edits the registration points. It refuses an existing
feature. Adapt the fields afterwards and build.

## Troubleshooting

- **Port 8095 in use** — `scripts/run-demo.ps1 -Port 8090`; the desktop reads
  `BLUEPRINT_API_URL`, which the launcher sets for you.
- **Firebird runtime missing** — rerun `scripts/prepare-deps.ps1`.
- **API exits immediately** — check `build\demo\api.err.log`; `BLUEPRINT_DB` and
  `BLUEPRINT_FB_CLIENT` must point to the demo database and `fbclient.dll`.
- **Forgot the administrator password** — delete `build\demo\blueprint-demo.fdb`
  and rerun `scripts/bootstrap-demo.ps1`; the database is disposable.
