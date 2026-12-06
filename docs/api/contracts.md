# HTTP API contracts

Base: `/v1` on `http://127.0.0.1:8080` (loopback only). JSON encoded UTF-8. The
server is a Dext v1.0.1 application (ADR 000); attribute controllers delegate to
application use cases and never contain business rules. Every request owns its
persistence context, transaction and identity; nothing is shared between worker
threads.

The desktop client consumes these routes through `Blueprint.Desktop.Api.pas`; it
never opens Firebird directly.

## Authentication

`POST /v1/auth/login` accepts `{"login":"...","password":"..."}` and returns a
session DTO. The token is a 64-character random hex string, stored as a hash in
`AUTH_SESSIONS` with an expiry. Send it as `Authorization: Bearer <token>` on
every authenticated route.

- Failed logins are throttled per remote address + login: after **5 failures in
  60 seconds** the server answers **429** until the window clears.
- Credentials longer than the schema allows (login > 100, password > 256) are
  rejected as **401 invalid credentials** before any database call, so a client
  cannot provoke a storage error.
- `POST /v1/auth/logout` revokes the current token (204). `GET /v1/auth/me`
  returns the identity and effective permissions.

There are no fixed production credentials. The first administrator is created
by an explicit local bootstrap command using operator-supplied environment
variables (`BLUEPRINT_ADMIN_LOGIN`, `BLUEPRINT_ADMIN_PASSWORD`, minimum 12
characters); the password is never stored in plaintext and must be removed from
the environment afterwards.

## Routes

| Verb | Route | Required permission | Success |
|---|---|---|---|
| GET | `/health` | none | 200 `{"status":"ok"}` |
| POST | `/v1/auth/login` | none | 200 session |
| POST | `/v1/auth/logout` | authenticated | 204 |
| GET | `/v1/auth/me` | authenticated | 200 identity |
| GET | `/v1/permissions` | authenticated | 200 permission catalog |
| GET | `/v1/customers` | `customers.read` | 200 page |
| POST | `/v1/customers` | `customers.write` | 201 + `Location` + `ETag` |
| GET | `/v1/customers/:id` | `customers.read` | 200 + `ETag` |
| PUT | `/v1/customers/:id` | `customers.write` | 200 + `ETag`; `If-Match` required |
| DELETE | `/v1/customers/:id` | `customers.delete` | 204; `If-Match` required |
| GET | `/v1/users` | `users.manage` | 200 page |
| POST | `/v1/users` | `users.manage` | 201 + `ETag` |
| PUT | `/v1/users/:id` | `users.manage` | 200 + `ETag`; `If-Match` required |
| DELETE | `/v1/users/:id` | `users.manage` | 204; `If-Match` required |
| GET | `/v1/roles` | `roles.manage` | 200 page |
| POST | `/v1/roles` | `roles.manage` | 201 + `ETag` |
| PUT | `/v1/roles/:id` | `roles.manage` | 200 + `ETag`; `If-Match` required |
| DELETE | `/v1/roles/:id` | `roles.manage` | 204; `If-Match` required |
| GET | `/v1/audit-logs` | `audit.read` | 200 page |
| GET | `/v1/system-logs` | `logs.read` | 200 page |
| GET | `/v1/dashboard` | `dashboard.read` | 200 counts |
| GET | `/v1/settings/preferences` | authenticated | 200 preferences |
| PUT | `/v1/settings/preferences` | authenticated | 200 preferences |

Authorization is **deny by default**: a missing permission is 403, a missing or
invalid session is 401, regardless of route existence. Permission names are
fixed in the domain: `customers.read`, `customers.write`, `customers.delete`,
`users.manage`, `roles.manage`, `audit.read`, `logs.read`, `dashboard.read`.

## Pagination, search and sort

Every list route accepts:

| Query | Default | Rules |
|---|---|---|
| `page` | 1 | integer ≥ 1 |
| `page_size` | 20 | integer 1..100 |
| `search` | empty | ≤ 120 characters; case-insensitive substring |
| `sort` | resource default | `field` ascending or `-field` descending |

The response envelope echoes the effective query:

```json
{"items":[...],"total":42,"page":2,"page_size":20,"sort":"-name"}
```

Sort tokens are validated twice: syntax (`[A-Za-z][A-Za-z0-9_]*`, optional `-`)
and a per-resource whitelist mapping the API field to a concrete column. Unknown
fields answer **422**; no client value ever reaches SQL as an identifier.
Pagination is stable because every ordering appends the table's key column as a
tiebreak.

| Resource | Sortable fields |
|---|---|
| Customers | `name`, `email`, `version` |
| Users | `login`, `display_name`, `active`, `version` |
| Roles | `code`, `display_name`, `version` |
| Audit logs | `action`, `actor_id`, `entity_type`, `correlation_id`, `occurred_at` |
| System logs | `level`, `event_name`, `message`, `correlation_id`, `occurred_at` |

List search columns: customers by name, users by display name, roles by display
name, audit logs by action code, technical logs by event name.

## Optimistic concurrency

Every mutable resource returns `ETag: "<version>"` and accepts
`If-Match: "<version>"` on update/delete (weak or unquoted forms are tolerated by
parsing the number). Missing `If-Match` on PUT/DELETE is **428**; a stale version
is **412**; a version match increments and returns the new `ETag`.

## Error model

```json
{"error":{"code":"validation_error","message":"Display name is required"},"request_id":"<id>"}
```

| Status | `error.code` | Cause |
|---|---|---|
| 400 | `malformed_request` | empty or invalid JSON body |
| 401 | `unauthenticated` | missing/expired/revoked token or bad credentials |
| 403 | `permission_denied` | authenticated but lacking the required permission |
| 404 | `not_found` | unknown id |
| 409 | `conflict` | unique constraint (e.g. duplicate email) |
| 412 | `version_conflict` | stale `If-Match` |
| 422 | `validation_error` | valid JSON violating a domain rule, bad sort field |
| 428 | `precondition_required` | PUT/DELETE without `If-Match` |
| 429 | `too_many_requests` | login throttle |
| 500 | `internal_error` | unexpected failure; details only in technical logs |

Message text is safe for display: SQL errors, passwords and stack traces are
never returned. Every 500 is also written to `SYSTEM_LOGS` as `ERROR
api.unhandled` with its correlation ID.

## Correlation IDs

Every request gets a UUID. If the client sends `X-Request-Id`, the server echoes
it; otherwise the server generates one and returns it in the same header. The ID
is attached to error bodies and to audit/technical log rows, so a support case
can be traced from a screenshot to a database row.

## DTOs

Session:

```json
{"token":"<64 hex>","expires_at":"2026-12-06T18:00:00Z",
 "user":{"id":"<uuid>","display_name":"...","permissions":["customers.read"]}}
```

Customer: `{"id","name","email","version"}`. User:
`{"id","login","display_name","active","version","role_ids":[...]}`. Role:
`{"id","code","display_name","version","permissions":[...]}`. Audit event:
`{"id","actor_id","action","entity_type","entity_id","correlation_id","occurred_at"}`.
Technical log: `{"id","level","event_name","message","correlation_id","occurred_at"}`.
Dashboard: `{"customers","users","roles","audit_events"}`. Preferences:
`{"theme_mode":"light|dark","palette":"<allowed palette>"}`.

## Security scope

Loopback-only deployment is intentional for the demo. TLS termination, cookie/CSRF
policy for browser consumers and external hardening are **not implemented**; do
not expose this server to an untrusted network as-is.
