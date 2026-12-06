# Persistence and transaction policy

Reference: RhemAlice Food ADR-0013 request context and ADR-0016 Firebird Embedded; this project is independent.

- Server process is the only database writer/reader; desktop accesses the Dext API.
- Create one persistence context per HTTP request, owning one FireDAC connection opened lazily. Never cross threads.
- Context owns the Trysil entity identity map. Do not free attached entities manually.
- Repositories perform queries and aggregate persistence, but **never begin or commit transactions**.
- Use cases initiate short transactions, perform authorization before writes, audit, commit; unexpected errors roll back.
- Authentication-session touches and mutation transactions can be sequential and distinct on the same connection; do not accidentally fuse them.
- Do not include HTTP network calls, user waits, heavy hashing, or UI code inside transactions.
- Use Firebird READ COMMITTED with read consistency, appropriate waits and prepared/parameterized SQL.
- Use UUID external id and technical `rowid` generated in Firebird; `version` is a concurrency token. Return ETag and enforce If-Match for changes.
- Firebird 5 Embedded does not require a service for local demo. Do not commit proprietary drivers or database files.

**Trysil integration decision:** the production RhemAlice project maps domain entities with Trysil attributes (`Trysil.Attributes/Types`). This blueprint prefers a portable, ORM-free domain and Infrastructure-only row mappings as an explicit educational tradeoff. If a single entity class is chosen for the reference implementation, document the departure in an ADR and keep Domain free of FireDAC/SQL.

**Dependency readiness:** Trysil Firebird driver internals and Dext controller/DI signatures must be verified against the pinned sources on the Delphi host before claiming an executable adapter. See [dependencies](../dependencies.md).
