# UC-CUSTOMERS — Reference CRUD

Actor: authenticated user with `customers.read` or `customers.write`, as appropriate.

## Create

Input: display name (required), email (optional), active flag. Generate UUID in application composition/injected factory, never from client-trusted numeric key. Validate name length and format, uniqueness of email when present (in DB adapter), and write audit event in the same transaction. Outcome: `CustomerId`, version=1, 201/ETag "1".

## Edit

Requires ID and If-Match version. Authorize first. Load aggregate, validate changes in entity, check optimistic version, persist in transaction, audit and return version incremented. Stale version: 412; absent If-Match: 428; missing record: 404.

## Delete

Explicit permission `customers.delete`, confirmation at UI layer, If-Match and audit. The domain must decide retention vs hard delete. Initial reference uses **explicit delete contract**, no silent substitution with inactive status.

## List

Paginated, searchable, sortable by allowlisted columns. All inputs parameterized and tenant-scoped if multi-tenant extension enabled. No raw client-driven SQL field selection.

## UI contract

Browse: maximal DataGrid. New/Edit: editor becomes visible and list hidden. Save returns list on success; Cancel discards and returns. Error remains in editor. Rhema VCL `TRhemIcons` and `IconName` for consistent iconography.

Tests: create invalid name; version mismatch; missing customer; repository rollback; permission denied with no mutation; success audits; list pagination.
