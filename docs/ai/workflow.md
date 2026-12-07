# Agent workflow — context-efficient Delphi development

## Start

1. Read `AGENTS.md` once; `CLAUDE.md` imports it.
2. Identify the changed layer and use the routing table.
3. `rg -n "Symbol|Pattern" src tests docs` before opening files; read only relevant line spans.
4. For a new feature follow the `delphi-feature-scaffolding` skill and `docs/architecture/FEATURE-STRUCTURE.md`; the current generators emit the legacy layout and are only a checklist until rewritten.
5. Make one bounded change at a time with `python scripts/validate.py fast`.
6. For use-case/API changes run focused tests; for UI run static DFM checks and targeted compilation.
7. Produce a single batch of real UI captures **only if visual layout changed and a human requests evidence**.
8. Before release, run `python scripts/validate.py full` and record exact environment/evidence.

## Prohibitions

- No 1,000+ line DFM reads for 'understanding conventions'.
- No Python GUI harness running repeatedly while changing trivial colors/margins.
- No full regression, repeated benchmark or screenshot loop for micro changes.
- No relabeling 'skipped tests' as passed.
- No API compilation for frontend-only token changes.
- No writing output to an application-owned production database; demo database must be temporary.

## Handoff

State files changed, behavior changed, exact commands executed, passed/failed/skipped counts and honest unresolved blockers. Keep `docs/validation.md` current. No token savings percentages without reproducible before/after measurements.
