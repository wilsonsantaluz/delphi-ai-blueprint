# Verification ledger

**Current state:** the blueprint is a working Windows demo. The Horse API and the
Rhema VCL desktop compile from this repository, a disposable Firebird 5 Embedded
database is created and migrated automatically, the first administrator is
bootstrapped from operator-supplied environment variables, and the full
validation profile runs static checks, DUnitX tests and the live
Firebird/API/desktop integration runner successfully. Visual evidence (Designer,
palette, light/dark screenshots) remains a separate, explicitly gated step. No
definitive release has been published.

## Validation profiles

| Command | What it does |
|---|---|
| `python scripts/validate.py fast` | Namespace, architecture boundaries, DFM, icon names and generator dry run; no compiler. |
| `python scripts/validate.py regression` | `fast` + the DUnitX executable named by `BLUEPRINT_TEST_EXE`; fails with **NOT VERIFIED** if absent. |
| `python scripts/validate.py full` | `regression` + `scripts/integration.ps1`: fresh disposable Firebird database, migrations, bootstrap, live HTTP assertions and desktop launch. Fails with **NOT VERIFIED** if a required artifact, Firebird runtime or compiler output is missing. |

Build inputs (all ignored by git):

```powershell
powershell -NoProfile -File scripts/prepare-deps.ps1
powershell -NoProfile -File scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl
```

## Evidence — 2026-12-06

Host: Windows 11 Home Single Language, build 26300. Compiler: Embarcadero Delphi
for Win32 **37.0** at `C:\Program Files (x86)\Embarcadero\Studio\37.0`,
configuration **Release / Win32**. Branch: `feat/complete-demo`. Commands run
from `C:\Work\delphi-ai-blueprint`.

| Command | Actual result |
|---|---|
| `powershell -NoProfile -File scripts/build.ps1 -Target CoreTests -Run` | PASS: **38 tests found, 38 passed**, 0 failed/errored/ignored/leaked. |
| `powershell -NoProfile -File scripts/build.ps1 -Target PersistenceTests -Run` with `BLUEPRINT_TEST_DB` and `BLUEPRINT_FB_CLIENT` | PASS: **6 tests found, 6 passed**. |
| `powershell -NoProfile -File scripts/test-migrations.ps1 -FirebirdRoot build/firebird-5.0.4-x86` | PASS: **5 migration scenarios**, including checksum rejection and rollback of failed DDL. |
| `powershell -NoProfile -File scripts/build.ps1 -Target HealthApi` | PASS: `build/Win32/bin/Blueprint.Api.Server.exe` compiled. |
| `powershell -NoProfile -File scripts/build.ps1 -Target Desktop -RhemaVclRoot C:\Work\rhema-vcl` | PASS: `build/Win32/bin/Blueprint.Desktop.exe` compiled against Rhema VCL v0.1.0. |
| `python scripts/validate.py full` with `BLUEPRINT_TEST_EXE` set to the built test executable | **FULL PASS**, exit 0: `FAST PASS`; DUnitX 38/38; migrations `001`, `002`, `003` applied to a fresh database; **52 integration assertions PASS**; `INTEGRATION PASS: 52 assertions`; `FULL PASS`. |

The integration run (`scripts/integration.ps1 -Port 0`) covers, against a
loopback server and a disposable database:

- health and anonymous 401; wrong password 401; admin login (64-character
  token); `me`; permission catalog (≥ 8 permissions);
- `X-Request-Id` echo; customer create 201 with `ETag "1"` and `Location`;
- PUT without `If-Match` → 428; stale `If-Match` → 412; matching `If-Match` →
  version 2 / `ETag "2"`; duplicate email → 409;
- deterministic seeded sort by `name` ascending, `-name` descending and `email`;
  echoed `sort` and `total`; stable two-page pagination; unknown field → 422;
  injection-shaped sort → 422;
- RBAC: a freshly created role with only `customers.read` permits listing and
  denies create, users, audit and roles (403);
- audit log contains the run's actions; technical log contains `server.starting`;
  oversized login (400 characters) → 401 (see corrections below);
- dashboard counts; preferences default `light`/`sage-green`, save
  `dark`/`ocean-blue`, reload, invalid palette → 422;
- logout 204 then `me` → 401; the desktop executable starts and stays alive for
  the smoke window.

The runner creates its database with `scripts/migrate-test-db.ps1 -Create`,
uses a random administrator login and password (`It-<guid>`, ≥ 12 characters),
removes `BLUEPRINT_ADMIN_PASSWORD` from the environment before starting the API,
runs the API bound to `127.0.0.1` on a free port, and deletes the disposable
database on exit unless `-KeepDatabase` is passed.

## Corrections verified during this pass

- **Login input of 400 characters produced a 500** (`EIBNativeException ...
  string right truncation, expected length 100`). The use case now rejects
  over-long login/password as 401 invalid credentials before touching Firebird;
  retest returns 401 and no `api.unhandled` row.
- **Duplicate customer email produced a 500** because Firebird 5's message
  wording was not recognised; integrity mapping now includes "duplicate value"
  and "unique index" and returns 409.
- **Unhandled 500s are now logged** as `ERROR api.unhandled` with the request
  correlation ID through a best-effort `TApiScope.LogEvent`; a fresh database
  also records an `INFO server.starting` lifecycle row so the technical log is
  never empty.
- **Sort fields are whitelisted per resource** with a key-column tiebreak, so
  ordering is deterministic and unknown/injection-shaped tokens answer 422.

## Dependencies

Verified: Horse **3.3.16** (commit `1a4157e0897a0d483ce02da1a15cdeff377e737f`,
MIT); Trysil **v2.1.0** (commit `5db6fdbc37dc446a7bf4c364fd7dda2e9083e92a`,
BSD-3-Clause); Firebird **5.0.4.1812 x86** official ZIP SHA256
`e46747ee167fb0b305bf2a7cec70964fa2499f58a7e5f89e64ff0ebac8f4768a`; Rhema VCL
checkout at tag **v0.1.0**, read as a pinned external dependency and never
copied into this repository.

Artifacts (ignored): `build/Win32/bin/*.exe`, downloaded runtime in
`build/firebird-5.0.4-x86`, disposable databases in `build/database-tests`.

## Limits and outstanding gates

- **Visual evidence is not executed.** Designer inspection, palette switching and
  light/dark screenshots remain the separate final gate; no iterative screenshot
  loop is used as development validation.
- TLS termination, cookie/CSRF policy and external network hardening are not
  implemented; the API binds loopback only and is a demo, not a production
  service.
- Linux/other compiler editions are unverified; the blueprint targets Delphi 13
  Florence Win32 on Windows.
- The Firebird download is prepared by script and never committed.
- **No definitive release/tag is published without the owner's authorization.**

Do not state that code is compiled, IDE-validated or production-ready without
matching host evidence recorded above.
