# Verification ledger

**Initial state:** Pascal sources and Windows MSBuild projects are provided but have **not been compiled in this environment**. A health-only Horse server is an example, not a complete authenticated API. Firebird migration is a draft awaiting a disposable Firebird 5 database.

| Validation | Status | Evidence |
|---|---|---|
| Repository initialized | Complete | GitHub commit history |
| Third-party dependencies pinned | Complete (manifest only) | dependencies/*.lock.json |
| Upstream Rhema icon names checked | Complete (source comparison) | 63 names from Rhema VCL v0.1.0 |
| Customers entity and application use cases | Source prepared, uncompiled | src/domain, src/application |
| DUnitX console tests and dproj | Source prepared, uncompiled | tests/delphi |
| Health-only Horse API and dproj | Source prepared, uncompiled | src/api |
| Trysil/Firebird repository adapter | Not implemented | Requires local Delphi 13 host |
| Firebird schema/migration runner | SQL draft, not executed | database/migrations |
| Rhema VCL Designer CRUD application | Template draft, not compiled | templates/screens |
| Static Python checks | Check in CI / locally | .github/workflows/static.yml |
| API authentication/RBAC and integration | Not implemented | docs/api/contracts.md |
| Visual evidence | Not executed | run only with explicit human approval |

## Validation profiles

- `python scripts/validate.py fast`: namespace, architecture, DFM, icon-name and generator checks; no Delphi execution.
- `python scripts/validate.py regression`: fast + existing DUnitX executable specified by `BLUEPRINT_TEST_EXE`. If absent, it fails with **NOT VERIFIED**, never silently passes.
- `python scripts/validate.py full`: deliberately fails closed pending a real API/Firebird/desktop integration test runner. Artifact paths alone do not prove runtime integration.
- `powershell -NoProfile -File scripts/build.ps1 -Target CoreTests -Run`: planned Delphi DUnitX compilation and execution.
- `powershell -NoProfile -File scripts/prepare-deps.ps1` then `scripts/build.ps1 -Target HealthApi`: planned Horse health-only compilation.

No claim of Boss/Community/Linux compatibility. The independent Rhema VCL upstream tests do not count as blueprint tests.

When Codex validates locally, record the Windows build identity, command lines, DUnitX counts, Firebird test database setup and real Designer screenshots here.
