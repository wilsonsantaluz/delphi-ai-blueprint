# ADR-0002 — Request-scoped Firebird

Status: accepted (initial design). Server uses Firebird 5 Embedded for local reference and FireDAC/Trysil in Infrastructure, with one persistence context/connection per request. Repositories never commit. Use cases own brief transactions. UUID is external business identity; Trysil may use a technical sequence-backed rowid, never exposed through HTTP. Version drives ETag/If-Match optimistic concurrency.

Consequences: no connection shared across threads, fewer hidden transaction boundaries, migrations required. Adapter and DUnitX tests await Delphi host validation.
