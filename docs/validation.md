# Verification ledger

**Initial state:** infrastructure/API/desktop integration has not been compiled in this environment. GitHub-hosted changes do not prove Delphi compilation. Static Python checks are available locally. Windows Delphi validation is the next gate.

| Validation | Status | Evidence |
|---|---|---|
| GitHub repository initialized | Completed | commits and pull request |
| Dependency references / versions | Documented | docs/dependencies.md |
| Domain/Application Pascal example | Source prepared | src/domain, src/application |
| API Horse integration | Not executed | requires pinned Horse and Delphi host |
| Trysil/Firebird integration | Not executed | requires pinned driver and test DB |
| Rhema VCL screen/Designer | Not executed | requires external Rhema VCL and Delphi IDE |
| DUnitX | Not executed | requires Windows Delphi host |
| Static fast validation | Not executed in host | python scripts/validate.py fast |
| Visual evidence | Not executed | only with explicit approval |

## Profiles

- `fast`: structure, namespace, dependency restrictions, JSON/SQL basic checks and DFM structure; no Delphi process unless explicitly requested.
- `regression`: `fast` + required DUnitX executable when installed/compiled; absence returns **SKIP**, not PASS.
- `full`: `regression` + checks for actual compiled API, GUI demo and verified database (configurable via paths), and fails if required evidence is absent.

Do not claim compatibility with Boss, Delphi Community or Linux without test evidence.
