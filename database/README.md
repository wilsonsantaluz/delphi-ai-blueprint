# Firebird Embedded reference schema

`migrations/001_initial.sql` was executed against a new disposable Firebird 5.0.4 database; see [host evidence](../docs/validation.md). It declares Customers, Users, Roles/Permissions, Audit and System Logs. It uses real Firebird sequences for technical Trysil ROWID, UUID text as external primary IDs and a monotonic VERSION concurrency token.

- Do not edit a deployed migration: append a new numbered migration.
- Do not apply this baseline to existing customer or restaurant databases.
- Do not seed a default administrator or password. The initial account must be bootstrapped securely and locally by a dedicated flow.
- Credentials are secrets; password hashing, migration history/checksum, request-scoped access and optimistic ETag enforcement belong to tested adapters.
- `scripts/migrate-test-db.ps1` records versions, filenames and SHA256 checksums, rejects changed or out-of-order migrations, and applies each migration and its ledger entry in one transaction. It accepts only disposable paths under `build/database-tests`; it is not a production deployment runner.
- `scripts/test-migrations.ps1 -FirebirdRoot <verified-runtime>` tests initial/repeated application, checksum rejection, failed DDL rollback, existing-file protection and path confinement. It retains isolated fixtures under `build/database-tests`.
- The Customers Infrastructure adapter is tested with FireDAC/Trysil; authentication, users/roles repositories and production migration deployment remain unfinished.
- Demo seeds contain only `example.invalid` fictional addresses and are never applied in production.
