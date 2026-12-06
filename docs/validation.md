# Verification ledger

**Current state:** Delphi 13 Win32 core tests, health-only Horse server, persistence tests and the existing desktop shell have compiled on the local Windows host. The authenticated REST API and Customers desktop CRUD are unfinished. This is not full handoff acceptance.

| Validation | Status | Evidence |
|---|---|---|
| Repository initialized | Complete | GitHub commit history |
| Third-party dependencies pinned | Verified local sources/archive | Exact commits and SHA256 below |
| Upstream Rhema icon names checked | Complete (source comparison) | 63 names from Rhema VCL v0.1.0 |
| Customers entity and application use cases | Compiled; 20 core tests passed | src/domain, src/application, tests/delphi |
| DUnitX console tests and dproj | Core and persistence executed | 20 + 6 tests; zero failed/errored/ignored |
| Health-only Horse API and dproj | Compiled and HTTP verified | Loopback 18080, HTTP 200 |
| Trysil/Firebird repository adapter | Compiled; 6 integration tests passed | Request-local connection/context; Customers and transactional audit |
| Firebird schema/migration runner | Disposable development runner tested | 5 migration scenarios passed; not a production installer |
| Rhema VCL Designer CRUD application | Template draft, not compiled | templates/screens |
| Static Python checks | Local fast passed | .github/workflows/static.yml |
| API authentication/RBAC and integration | Not implemented | docs/api/contracts.md |
| Desktop shell | Compiled Win32 | Rhema VCL v0.1.0 external checkout |
| Visual evidence | Not executed | Designer/palette/new-screen/light/dark evidence still required |

## Validation profiles

- `python scripts/validate.py fast`: namespace, architecture, DFM, icon-name and generator checks; no Delphi execution.
- `python scripts/validate.py regression`: fast + existing DUnitX executable specified by `BLUEPRINT_TEST_EXE`. If absent, it fails with **NOT VERIFIED**, never silently passes.
- `python scripts/validate.py full`: deliberately fails closed pending a real API/Firebird/desktop integration test runner. Artifact paths alone do not prove runtime integration.
- `powershell -NoProfile -File scripts/build.ps1 -Target CoreTests -Run`: Delphi DUnitX compilation and execution.
- `powershell -NoProfile -File scripts/build.ps1 -Target PersistenceTests -Run`: real disposable Firebird tests; requires `BLUEPRINT_TEST_DB` and `BLUEPRINT_FB_CLIENT`.
- `powershell -NoProfile -File scripts/prepare-deps.ps1` then `scripts/build.ps1 -Target HealthApi`: pinned sources and Horse health-only compilation.

No claim of Boss/Community/Linux compatibility. The independent Rhema VCL upstream tests do not count as blueprint tests.

When Codex validates locally, record the Windows build identity, command lines, DUnitX counts, Firebird test database setup and real Designer screenshots here.

## Local execution — 2026-12-05

Host reports Windows 10 Home Single Language, version 2009, OS build 26300. Compiler: Embarcadero Delphi for Win32 **37.0**, installed at `C:\Program Files (x86)\Embarcadero\Studio\37.0`. Configuration: **Release / Win32**. Work branch: `work/local-codex-handoff`, based on `feat/initial-blueprint` at `3e3faa4`.

Commands executed from `C:\Work\delphi-ai-blueprint`:

| Command | Actual result |
|---|---|
| `python scripts/validate.py fast` | PASS; architecture, DFM, 63 icon names, generator dry run |
| `python scripts/validate.py regression` with `BLUEPRINT_TEST_EXE=build/Win32/bin/Blueprint.Tests.exe` (absolute path) | PASS; static checks and all 20 core tests executed |
| `python scripts/validate.py full` with existing core/API/desktop/DB artifact paths configured | INCOMPLETE, nonzero exit as designed: integration runner/visual acceptance still absent; core 20 tests passed before the gate rejected closure |
| `powershell -NoProfile -File scripts/prepare-deps.ps1` | PASS after fixing invalid `$name:` interpolation; both exact commits verified, no tracked source changes |
| `powershell -NoProfile -File scripts/build.ps1 -Target CoreTests -Run` | PASS: 20 found/passed, 0 ignored/leaked/failed/errored |
| `powershell -NoProfile -File scripts/build.ps1 -Target HealthApi` | PASS; real executable compiled |
| `.\build\Win32\bin\Blueprint.Api.Server.exe 18080` then `Invoke-WebRequest http://127.0.0.1:18080/health -UseBasicParsing` | HTTP 200, body `{"status":"ok"}`; `Get-NetTCPConnection -State Listen -LocalPort 18080` confirmed **127.0.0.1** only |
| `powershell -NoProfile -File scripts/migrate-test-db.ps1 -FirebirdRoot build/firebird-5.0.4-x86 -Database C:/Work/delphi-ai-blueprint/build/database-tests/handoff-001.fdb -Create` | PASS; fresh database and version/checksum ledger created; 001 applied |
| Same migration command without `-Create` | PASS; 001 unchanged, no replay |
| `powershell -NoProfile -File scripts/test-migrations.ps1 -FirebirdRoot C:/Work/delphi-ai-blueprint/build/firebird-5.0.4-x86` | PASS: 5 scenarios, including checksum rejection and failed DDL rollback; disposable fixtures retained |
| `powershell -NoProfile -File scripts/build.ps1 -Target PersistenceTests -Run` with environment below | PASS: 6 found/passed, 0 ignored/leaked/failed/errored |
| `powershell -NoProfile -File scripts/build.ps1 -Target Desktop -RhemaVclRoot C:/Work/rhema-vcl` | PASS: existing shell compiled; no Designer/runtime visual claim |

Persistence test environment:

```powershell
$env:BLUEPRINT_TEST_DB = 'C:\Work\delphi-ai-blueprint\build\database-tests\handoff-001.fdb'
$env:BLUEPRINT_FB_CLIENT = 'C:\Work\delphi-ai-blueprint\build\firebird-5.0.4-x86\fbclient.dll'
powershell -NoProfile -File scripts/build.ps1 -Target PersistenceTests -Run
```

Verified dependencies: Horse **3.3.16**, commit `1a4157e0897a0d483ce02da1a15cdeff377e737f`; Trysil **v2.1.0**, commit `5db6fdbc37dc446a7bf4c364fd7dda2e9083e92a`; Firebird **5.0.4.1812 x86** official ZIP SHA256 `e46747ee167fb0b305bf2a7cec70964fa2499f58a7e5f89e64ff0ebac8f4768a`. Rhema checkout `C:\Work\rhema-vcl` reports exact tag **v0.1.0**, clean tracked files, and was only read. Horse MIT and Trysil BSD-3-Clause license texts checked locally. No pins changed.

Artifacts, all ignored: `build\Win32\bin\Blueprint.Tests.exe`, `Blueprint.Persistence.Tests.exe`, `Blueprint.Api.Server.exe`, `Blueprint.Desktop.exe`; downloaded runtime in `build\firebird-5.0.4-x86`; disposable databases in `build\database-tests`. Baseline migration SHA256: `e9c787ec6c6a9b7a9400270be1a21389e799c6b32bad38c102e56c011d2c1372`.

Corrections verified: replace unavailable `TryStringToGUID` with RTL `StringToGUID` and translate conversion errors to domain validation; distinguish absent customer on delete from stale version; parameterize Customer SQL; map internal ROWID only in Infrastructure; explicitly enable FireDAC Embedded mode; require application-owned transactions; roll back pending writes during scope cleanup; reject cross-thread scope use. FireDAC emits H2219 for the RTTI-mapped ROWID field, which is read by Trysil rather than direct Pascal access.

Diagnostic failures encountered and corrected: original core compilation (unknown UUID helper), original dependency script parse error, port 8080 already occupied (left untouched), FireDAC attempting server authentication without Embedded enabled, and conflicting FireDAC transaction flags. Read consistency uses Firebird 5's default `ReadConsistency=1`; adding an explicit `read_consistency` TPB alongside FireDAC's generated `rec_version` is invalid. Lock wait is explicitly enabled with a five-second lock timeout. The disposable runtime's local `firebird.conf` selects `Providers = Engine13`, preventing fallback to an installed server; no global configuration was changed. See [Firebird provider configuration](https://firebirdsql.org/file/documentation/html/en/refdocs/fbconf/firebird-configuration-reference.html) and the installed Delphi 37.0 FireDAC sources.

Outstanding acceptance work: production migration deployment; authenticated Customers REST CRUD with ETag/If-Match, pagination, error/correlation middleware; users, roles/RBAC, secure password and session lifecycle, technical logs; API composition/request lifecycle; Customers browse/edit desktop and API client; actual Delphi Designer and palette inspection plus one light/dark runtime evidence set. Existing shell compilation is not CRUD or IDE acceptance. No production/client database was opened, no external repository source was modified, no IDE registry setting was changed, and no tag/release was created.
