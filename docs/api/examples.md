# API usage examples

All examples assume the demo server from `scripts/run-demo.ps1` (or
`Blueprint.Api.Server.exe 8095`) listening on `http://127.0.0.1:8095`.
`$TOKEN` is the `token` returned by login. Never commit real credentials.

## Log in

PowerShell:

```powershell
$login = Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8095/v1/auth/login `
  -ContentType 'application/json' `
  -Body (@{ login = 'demo-admin'; password = $env:BLUEPRINT_DEMO_PASSWORD } | ConvertTo-Json)
$token = $login.token
$headers = @{ Authorization = "Bearer $token" }
```

curl (Git Bash/WSL):

```bash
TOKEN=$(curl -s -X POST http://127.0.0.1:8095/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"login":"demo-admin","password":"'"$BLUEPRINT_DEMO_PASSWORD"'"}' \
  | python -c 'import json,sys; print(json.load(sys.stdin)["token"])')
```

## List customers with paging, search and sort

```bash
curl -s "http://127.0.0.1:8095/v1/customers?page=1&page_size=20&search=Example&sort=name" \
  -H "Authorization: Bearer $TOKEN"
```

The envelope echoes `total`, `page`, `page_size` and `sort`. Sort accepts
`name`, `email`, `version`, and a leading `-` for descending. Anything else is
422.

## Create, update and delete with ETag/If-Match

```bash
# Create: note the ETag response header and the Location body field.
curl -si -X POST http://127.0.0.1:8095/v1/customers \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"name":"New Example","email":"new@example.invalid"}'

# Update requires the version you last read.
curl -si -X PUT http://127.0.0.1:8095/v1/customers/<id> \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -H 'If-Match: "1"' \
  -d '{"name":"Renamed Example","email":"new@example.invalid"}'

# Delete requires the current version too.
curl -si -X DELETE http://127.0.0.1:8095/v1/customers/<id> \
  -H "Authorization: Bearer $TOKEN" -H 'If-Match: "2"'
```

Expected statuses: 201 create, 200 update, 204 delete, **428** without
`If-Match`, **412** when the version is stale, **409** on a duplicate email.

## Demonstrate deny-by-default RBAC

1. As administrator, create a role with only `customers.read`
   (`POST /v1/roles` with `{"code":"viewers","display_name":"Viewers","permissions":["customers.read"]}`).
2. Create a user assigned to that role (`POST /v1/users` with `login`,
   `display_name`, `password`, `role_ids`).
3. Log in as that user:
   - `GET /v1/customers` → 200
   - `POST /v1/customers` → 403
   - `GET /v1/users` → 403
   - `GET /v1/audit-logs` → 403

## Observability

```bash
# Business audit trail (requires audit.read)
curl -s "http://127.0.0.1:8095/v1/audit-logs?sort=-occurred_at&page_size=10" \
  -H "Authorization: Bearer $TOKEN"

# Technical logs (requires logs.read); a fresh server logs server.starting.
curl -s "http://127.0.0.1:8095/v1/system-logs?sort=-occurred_at&page_size=10" \
  -H "Authorization: Bearer $TOKEN"
```

Every response carries `X-Request-Id`. Send your own to correlate client and
server logs:

```bash
curl -si http://127.0.0.1:8095/health -H 'X-Request-Id: 4d3f...'
```

## Preferences

```bash
curl -s http://127.0.0.1:8095/v1/settings/preferences \
  -H "Authorization: Bearer $TOKEN"

curl -s -X PUT http://127.0.0.1:8095/v1/settings/preferences \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"theme_mode":"dark","palette":"ocean-blue"}'
```

Invalid values (other theme modes or palettes outside the Rhema set) answer 422.
