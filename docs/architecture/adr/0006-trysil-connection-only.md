# ADR-0006 — Trysil provides the connection only

Status: **accepted** (owner decision, 2026-12-07). Supersedes the Trysil row
mapping allowed by ADR-0002.

## Context

Trysil mapped a single read (`FindById` of Customer). Every other statement was
parameterized FireDAC SQL, so repositories followed two styles.

## Decision

Infrastructure keeps `TTFirebirdSQLConnection` for driver and connection
registration. Repositories use parameterized FireDAC SQL only; there is no
`TTContext` and no mapped row class.

## Consequences

One repository style, which the feature generator copies. The technical `ROWID`
columns and sequences stay in the schema (applied migrations are not edited) and
are never read by the application. Adopting an ORM later needs a new ADR.
