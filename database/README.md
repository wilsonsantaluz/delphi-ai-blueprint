# Firebird Embedded reference schema

`migrations/001_initial.sql` is a Firebird 5 **isql-oriented draft**, not yet run in the blueprint. It declares Customers, Users, Roles/Permissions, Audit and System Logs. It uses real Firebird sequences for technical Trysil ROWID, UUID text as external primary IDs and a monotonic VERSION concurrency token.

- Do not edit a deployed migration: append a new numbered migration.
- Do not apply this baseline to existing customer or restaurant databases.
- Do not seed a default administrator or password. The initial account must be bootstrapped securely and locally by a dedicated flow.
- Credentials are secrets; password hashing, migration history/checksum, request-scoped access and optimistic ETag enforcement belong to tested adapters.
- The SQL does **not yet** implement the full Trysil adapter or migrations runner. Test exact Firebird dialect and constraints under a disposable database before releasing an installer.
- Demo seeds contain only `example.invalid` fictional addresses and are never applied in production.
