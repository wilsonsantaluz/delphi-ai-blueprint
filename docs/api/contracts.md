# HTTP API — proposed contracts (not deployed yet)

Base: `/v1`. JSON encoded UTF-8. Controllers adapt HTTP to application use cases; they are stateless and cannot open connections or embed business rules.

| Verb | Route | Response |
|---|---|---|
| GET | /health | 200 health DTO; no secrets |
| GET | /v1/customers?search=&page=1&page_size=20 | 200 list + total + paging |
| POST | /v1/customers | 201 created + Location + ETag |
| GET | /v1/customers/:id | 200 + ETag or 404 |
| PUT | /v1/customers/:id | 200 + ETag; If-Match required |
| DELETE | /v1/customers/:id | 204; If-Match required |
| GET | /v1/users | 200 authorized list |
| GET/POST/PUT/DELETE | /v1/roles | RBAC-scoped operations |
| GET | /v1/audit-logs | Admin-only, append-only audit |
| GET | /v1/system-logs | Admin-only technical event summaries |

No route is active in the initial code scaffold; implement handlers and authorization before advertising API functionality.

Error format:

```json
{"error":{"code":"validation_error","message":"Display name is required"},"request_id":"uuid"}
```

HTTP codes: 400 malformed JSON, 401 no valid session, 403 forbidden role/permission, 404 not found, 409 duplicate, 412 stale If-Match, 422 valid JSON violating domain rule, 428 missing If-Match and 500 unexpected failure. Correlation IDs are logged with redaction. Never expose SQL errors, passwords or stack traces.

**Security:** write routes must enforce authentication/permission, CSRF/credential policy for browser consumers, rate limiting for authentication, and idempotency where required. HTTP-only deployment restricted to trusted development networks until TLS and session policy are validated.
