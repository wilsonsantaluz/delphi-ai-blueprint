# Local Codex handoff — complete and verify the Delphi AI Blueprint

Repository: https://github.com/wilsonsantaluz/delphi-ai-blueprint
Branch: `feat/initial-blueprint`.
Read `AGENTS.md`, `docs/validation.md`, then only relevant docs. Preserve commits and work on a new branch from this PR branch. Do not modify food-system or rhema-vcl.

## Target

Delphi 13 Florence, Win32 (first validation), Horse 3.3.16, Trysil v2.1.0, Firebird 5.0.4 Embedded and independently installed Rhema VCL v0.1.0.

### Do the work in this order

1. Verify `python scripts/validate.py fast` and `scripts/prepare-deps.ps1`. Confirm exact pinned source hashes; don't upgrade dependencies without recording changes.
2. Build DUnitX core with `scripts/build.ps1 -Target CoreTests -Run`. Fix any Pascal/compiler issues without weakening architecture, version behavior or tests. Extend tests to cover Customers use cases, scoped transactions, rollback, authorization and optimistic concurrency.
3. Compile and run the health-only Horse server with `-Target HealthApi`. Verify `GET /health` on loopback; no non-loopback exposure until authentication/TLS are properly implemented.
4. Test the Firebird 5 SQL in a fresh temporary database. Implement versioned/checksummed migrations and tests. Never open any existing client or RhemAlice database.
5. Implement request-scoped FireDAC/Trysil context, row mappings, parameterized repositories, unit-of-work and safe cleanup. Domain and Application must remain independent of FireDAC/Horse/VCL. UUID IDs remain external; Trysil ROWID remains internal; ETag/If-Match is enforced.
6. Finish Customers REST CRUD, users, roles/RBAC, business audit and technical logs. Add authentication, secure password storage/verification with vetted primitives, deny-by-default permissions, error mapping and correlation IDs. No seeded production credentials, no plain text password storage.
7. Compile `src/desktop/Blueprint.Desktop.dproj` using `RHEMA_VCL_ROOT`. Open the DFM in the Delphi Designer, validate visual and component registration. Complete the Shell and Customers browse/edit screens using controllers and the API only. Browse mode is grid-full; New/Edit shows embedded editor, Cancel hides it, Delete requires confirmation, no business logic in forms.
8. Reuse Rhema VCL's **existing 63 icons** via `IconName`, `TitleIcon` and `TRhemIcons`; menu/CRUD examples already use verified names. Do not copy .res, Skia scripts or sources from Rhema. Theme via `TRhemTheme.Configure` and semantic tokens.
9. Run focused DUnitX/API tests during development, full suite once at closure. Capture one set of actual Windows IDE screenshots for the new screen and alternate theme, not repeated automatic GUI capture loops.
10. Update docs/validation.md with actual commands, test counts, passed/failed/skipped and screenshots; update README only to state capabilities that truly work. Submit PR; no tag/release without owner approval.

## Guardrails

- Search before read, bounded source inspection, never dump all DFMs.
- One AGENTS.md as canonical; no duplicated giant prompt in CLAUDE.md.
- No arbitrary token benchmarks or Python GUI harness loops.
- No production DB touches, global IDE registry modifications, credentials, source changes to Rhema VCL or RhemAlice Food.
- Honest blockers: do not mark full validation PASS merely because executables exist.
- If compilation reveals incompatible VCL properties or DFM structure, fix the source and use the actual installed Delphi 13 + Rhema VCL Designer as final authority.

## Evidence to deliver

Compiled project paths; exact Windows/Delphi target; Horse/Trysil/Firebird versions; real DUnitX counts; API integration/HTTP examples; generated temporary database/migrations outcome; designer screenshot, installed palette screenshot, light/dark runtime screenshots; commits and outstanding compatibility gaps.
