#Requires -Version 5.1
<#
  Real integration runner for `python scripts/validate.py full`.

  It creates a disposable Firebird 5 database, applies every migration, seeds a
  throwaway administrator, starts the compiled Horse API, exercises the REST
  contract over HTTP (auth, RBAC, CRUD, ETag, sorting, pagination, audit,
  technical logs, preferences), starts the compiled desktop executable once as
  a launch check, and then removes the database and stops every process.

  It never touches a business database and never prints a secret: the demo
  administrator password is generated per run and only lives in this process.
#>
param(
  [string]$FirebirdRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'build\firebird-5.0.4-x86'),
  [string]$ApiExe = (Join-Path (Split-Path -Parent $PSScriptRoot) 'build\Win32\bin\Blueprint.Api.Server.exe'),
  [string]$DesktopExe = (Join-Path (Split-Path -Parent $PSScriptRoot) 'build\Win32\bin\Blueprint.Desktop.exe'),
  [int]$Port = 0,
  [switch]$KeepDatabase,
  [switch]$SkipDesktop
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot
$script:Failures = 0
$script:Results = New-Object System.Collections.Generic.List[string]
$script:Cleanup = New-Object System.Collections.Generic.List[scriptblock]

function Check($Condition, [string]$Label) {
  if ($Condition) {
    $script:Results.Add("PASS $Label")
    Write-Output "PASS $Label"
  } else {
    $script:Failures++
    $script:Results.Add("FAIL $Label")
    Write-Output "FAIL $Label"
  }
}

function Get-FreePort {
  $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
  $listener.Start()
  try { return ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port }
  finally { $listener.Stop() }
}

function Invoke-Api {
  param(
    [string]$Method,
    [string]$Path,
    $Body,
    [string]$Token,
    [hashtable]$ExtraHeaders
  )
  $headers = @{ 'Content-Type' = 'application/json' }
  if ($Token) { $headers['Authorization'] = "Bearer $Token" }
  if ($ExtraHeaders) { foreach ($key in $ExtraHeaders.Keys) { $headers[$key] = $ExtraHeaders[$key] } }
  $params = @{
    Method = $Method
    Uri = "$script:Base$Path"
    Headers = $headers
    UseBasicParsing = $true
    TimeoutSec = 20
  }
  if ($null -ne $Body) {
    $params.Body = [System.Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Depth 8 -Compress))
  }
  try {
    $response = Invoke-WebRequest @params
    $parsed = $null
    if (-not [string]::IsNullOrWhiteSpace([string]$response.Content)) {
      try { $parsed = $response.Content | ConvertFrom-Json } catch { $parsed = $null }
    }
    return [pscustomobject]@{
      Status = [int]$response.StatusCode
      Body = $parsed
      Headers = $response.Headers
      Raw = [string]$response.Content
    }
  } catch {
    $status = 0
    if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
    $text = $_.ErrorDetails.Message
    $parsed = $null
    if ($text) { try { $parsed = $text | ConvertFrom-Json } catch { $parsed = $null } }
    return [pscustomobject]@{ Status = $status; Body = $parsed; Headers = @{}; Raw = $text }
  }
}

function HeaderValue($Headers, [string]$Name) {
  if (-not $Headers) { return '' }
  $value = $Headers[$Name]
  if ($null -eq $value) { return '' }
  if ($value -is [array]) { return [string]$value[0] }
  return [string]$value
}

function Invoke-SqlFile([string]$Database, [string]$Sql) {
  $isql = Join-Path $FirebirdRoot 'isql.exe'
  $temp = Join-Path (Split-Path -Parent $Database) ([guid]::NewGuid().ToString() + '.sql')
  try {
    [IO.File]::WriteAllText($temp, $Sql, (New-Object System.Text.UTF8Encoding($false)))
    $ErrorActionPreference = 'Continue'
    $output = & $isql -bail -q -user SYSDBA -charset UTF8 -i $temp $Database 2>&1
    $exit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($exit -ne 0) { throw "isql failed: $($output -join ' ')" }
    return ($output -join "`n")
  } finally {
    Remove-Item -LiteralPath $temp -ErrorAction SilentlyContinue
  }
}

# ---------------------------------------------------------------- preconditions
foreach ($required in @(
  @{ Path = (Join-Path $FirebirdRoot 'isql.exe');   Label = 'Firebird isql.exe' },
  @{ Path = (Join-Path $FirebirdRoot 'fbclient.dll'); Label = 'Firebird fbclient.dll' },
  @{ Path = $ApiExe;     Label = 'compiled API executable' },
  @{ Path = $DesktopExe; Label = 'compiled desktop executable' }
)) {
  if (-not (Test-Path -LiteralPath $required.Path)) {
    throw "NOT VERIFIED: missing $($required.Label) at $($required.Path). Build it first."
  }
}
if (-not $Port) { $Port = Get-FreePort }
$script:Base = "http://127.0.0.1:$Port"
$dbDir = Join-Path $root 'build\database-tests'
New-Item -ItemType Directory -Force $dbDir | Out-Null
$dbPath = Join-Path $dbDir ('integration-' + [guid]::NewGuid().ToString('N') + '.fdb')

$adminLogin = 'integration-admin'
$adminPassword = 'It-' + [guid]::NewGuid().ToString('N')
$runToken = [guid]::NewGuid().ToString('N').Substring(0, 8)
$apiProcess = $null
$desktopProcess = $null
$apiOut = Join-Path $dbDir 'integration-api.out'
$apiErr = Join-Path $dbDir 'integration-api.err'

try {
  # ------------------------------------------------------------- database
  & (Join-Path $PSScriptRoot 'migrate-test-db.ps1') -FirebirdRoot $FirebirdRoot -Database $dbPath -Create | ForEach-Object { Write-Output $_ }

  $version = Invoke-SqlFile $dbPath 'SET HEADING OFF; SELECT COUNT(*) FROM BLUEPRINT_MIGRATIONS;'
  Check (($version -join '').Trim() -eq '3') "database received all 3 migrations ($($version -join ' '))"

  # ------------------------------------------------------------- bootstrap
  $env:BLUEPRINT_DB = $dbPath
  $env:BLUEPRINT_FB_CLIENT = (Join-Path $FirebirdRoot 'fbclient.dll')
  $env:BLUEPRINT_ADMIN_LOGIN = $adminLogin
  $env:BLUEPRINT_ADMIN_PASSWORD = $adminPassword
  $script:Cleanup.Add({ Remove-Item Env:\BLUEPRINT_DB -ErrorAction SilentlyContinue })
  $script:Cleanup.Add({ Remove-Item Env:\BLUEPRINT_FB_CLIENT -ErrorAction SilentlyContinue })
  $script:Cleanup.Add({ Remove-Item Env:\BLUEPRINT_ADMIN_LOGIN -ErrorAction SilentlyContinue })
  $script:Cleanup.Add({ Remove-Item Env:\BLUEPRINT_ADMIN_PASSWORD -ErrorAction SilentlyContinue })
  $script:Cleanup.Add({ Remove-Item Env:\BLUEPRINT_API_URL -ErrorAction SilentlyContinue })

  $bootstrap = & $ApiExe --bootstrap 2>&1
  $bootstrapExit = $LASTEXITCODE
  Check ($bootstrapExit -eq 0 -and (($bootstrap -join "`n") -match 'Administrator account created')) 'bootstrap created the administrator'
  Check ($bootstrapExit -eq 0 -and (($bootstrap -join "`n") -notmatch 'requires an empty users table')) 'bootstrap ran against the fresh database'
  # The server must never start with the seeding credential in its environment.
  Remove-Item Env:\BLUEPRINT_ADMIN_PASSWORD -ErrorAction SilentlyContinue

  # ------------------------------------------------------------- start API
  $apiProcess = Start-Process -FilePath $ApiExe -ArgumentList ([string]$Port) -PassThru -WindowStyle Hidden `
    -RedirectStandardOutput $apiOut -RedirectStandardError $apiErr
  $script:Cleanup.Add({ if ($script:apiProcess -and -not $script:apiProcess.HasExited) { Stop-Process -Id $script:apiProcess.Id -Force -ErrorAction SilentlyContinue } })

  $deadline = (Get-Date).AddSeconds(30)
  $healthy = $false
  while ((Get-Date) -lt $deadline -and -not $healthy) {
    try {
      $probe = Invoke-Api GET '/health' $null ''
      if ($probe.Status -eq 200) { $healthy = $true } else { Start-Sleep -Milliseconds 500 }
    } catch { Start-Sleep -Milliseconds 500 }
  }
  if (-not $healthy) {
    $err = ''
    if (Test-Path $apiErr) { $err = Get-Content $apiErr -Raw -ErrorAction SilentlyContinue }
    throw "API did not become healthy at $script:Base. stderr: $err"
  }
  Check $true 'API started and /health answered 200 on loopback'

  $health = Invoke-Api GET '/health' $null ''
  Check ($health.Body.status -eq 'ok') 'health body reports ok'

  # ------------------------------------------------------------- auth
  $anonymous = Invoke-Api GET '/v1/customers' $null ''
  Check ($anonymous.Status -eq 401) 'anonymous customer list is rejected with 401'

  $badLogin = Invoke-Api POST '/v1/auth/login' @{ login = $adminLogin; password = 'definitely-wrong' }
  Check ($badLogin.Status -eq 401) 'wrong password is rejected with 401'

  $login = Invoke-Api POST '/v1/auth/login' @{ login = $adminLogin; password = $adminPassword }
  Check ($login.Status -eq 200) 'administrator login returns 200'
  $adminToken = $login.Body.token
  Check ($adminToken -and $adminToken.Length -eq 64) 'session token is 64 characters'

  $me = Invoke-Api GET '/v1/auth/me' $null $adminToken
  Check ($me.Status -eq 200 -and $me.Body.display_name) 'me returns the signed-in identity'

  $perms = Invoke-Api GET '/v1/permissions' $null $adminToken
  Check ($perms.Status -eq 200 -and $perms.Body.permissions.Count -ge 8) 'permission catalog is exposed'

  $echo = Invoke-Api GET '/health' $null '' @{ 'X-Request-Id' = 'integration-correlation-1' }
  Check ((HeaderValue $echo.Headers 'X-Request-Id') -eq 'integration-correlation-1') 'X-Request-Id is echoed'

  # ------------------------------------------------------------- customers and ETag
  $created = Invoke-Api POST '/v1/customers' @{ name = "ETag $runToken"; email = "etag.$runToken@example.test" } $adminToken
  Check ($created.Status -eq 201) 'customer create returns 201'
  $customerId = $created.Body.id
  Check ((HeaderValue $created.Headers 'ETag') -eq '"1"') 'create returns ETag "1"'
  Check ((HeaderValue $created.Headers 'Location') -eq "/v1/customers/$customerId") 'create returns Location'

  $noMatch = Invoke-Api PUT "/v1/customers/$customerId" @{ name = 'No precondition' } $adminToken
  Check ($noMatch.Status -eq 428) 'update without If-Match is rejected with 428'

  $stale = Invoke-Api PUT "/v1/customers/$customerId" @{ name = 'Stale write' } $adminToken @{ 'If-Match' = '"99"' }
  Check ($stale.Status -eq 412) 'stale If-Match is rejected with 412'

  $updated = Invoke-Api PUT "/v1/customers/$customerId" @{ name = "ETag updated $runToken"; email = "etag.$runToken@example.test" } $adminToken @{ 'If-Match' = '"1"' }
  Check ($updated.Status -eq 200 -and $updated.Body.version -eq 2) 'matching If-Match updates and bumps the version'
  Check ((HeaderValue $updated.Headers 'ETag') -eq '"2"') 'update returns ETag "2"'

  $duplicate = Invoke-Api POST '/v1/customers' @{ name = 'Duplicate'; email = "etag.$runToken@example.test" } $adminToken
  Check ($duplicate.Status -eq 409) 'duplicate unique email is reported as 409 conflict'

  $deleteStale = Invoke-Api DELETE "/v1/customers/$customerId" $null $adminToken @{ 'If-Match' = '"1"' }
  Check ($deleteStale.Status -eq 412) 'delete with stale If-Match is rejected with 412'

  # ------------------------------------------------------------- sorting and paging
  # A token that only appears in the seeded names keeps the fixture independent
  # of customers created earlier in the run.
  $sortToken = 'S' + [guid]::NewGuid().ToString('N').Substring(0, 8)
  $seed = @(
    @{ name = "Charlie $sortToken"; email = "charlie.$sortToken@sort.test" },
    @{ name = "Alpha $sortToken";   email = "alpha.$sortToken@sort.test"   },
    @{ name = "Bravo $sortToken";   email = "bravo.$sortToken@sort.test"   }
  )
  foreach ($c in $seed) {
    $r = Invoke-Api POST '/v1/customers' $c $adminToken
    Check ($r.Status -eq 201) "seeded $($c.name)"
  }

  $asc = Invoke-Api GET "/v1/customers?search=$sortToken&sort=name&page=1&page_size=10" $null $adminToken
  Check ((@($asc.Body.items | ForEach-Object { $_.name }) -join ',') -eq "Alpha $sortToken,Bravo $sortToken,Charlie $sortToken") 'sort=name returns ascending order'
  $desc = Invoke-Api GET "/v1/customers?search=$sortToken&sort=-name&page=1&page_size=10" $null $adminToken
  Check ((@($desc.Body.items | ForEach-Object { $_.name }) -join ',') -eq "Charlie $sortToken,Bravo $sortToken,Alpha $sortToken") 'sort=-name returns descending order'
  $byEmail = Invoke-Api GET "/v1/customers?search=$sortToken&sort=email&page=1&page_size=10" $null $adminToken
  Check ((@($byEmail.Body.items | ForEach-Object { $_.name }) -join ',') -eq "Alpha $sortToken,Bravo $sortToken,Charlie $sortToken") 'sort=email returns ascending order'
  Check ($asc.Body.sort -eq 'name' -and $asc.Body.total -eq 3) 'page echoes sort and total'

  $page1 = Invoke-Api GET "/v1/customers?search=$sortToken&sort=name&page=1&page_size=2" $null $adminToken
  $page2 = Invoke-Api GET "/v1/customers?search=$sortToken&sort=name&page=2&page_size=2" $null $adminToken
  $paged = @($page1.Body.items + $page2.Body.items | ForEach-Object { $_.name })
  Check (($paged -join ',') -eq "Alpha $sortToken,Bravo $sortToken,Charlie $sortToken") 'pagination is stable with a key tiebreak'

  $unsupported = Invoke-Api GET "/v1/customers?search=$sortToken&sort=unknown_field" $null $adminToken
  Check ($unsupported.Status -eq 422) 'unsupported sort field is rejected with 422'
  $injection = Invoke-Api GET '/v1/customers?sort=name%3Bdrop%20table%20x' $null $adminToken
  Check ($injection.Status -eq 422) 'injection-shaped sort is rejected with 422'

  # ------------------------------------------------------------- RBAC deny-by-default
  $role = Invoke-Api POST '/v1/roles' @{ code = "readers-$runToken"; display_name = "Readers $runToken"; permissions = @('customers.read') } $adminToken
  Check ($role.Status -eq 201) 'role with customers.read is created'
  $roleId = $role.Body.id

  $readerPassword = 'Rd-' + [guid]::NewGuid().ToString('N')
  $readerLogin = "reader.$runToken"
  $reader = Invoke-Api POST '/v1/users' @{ login = $readerLogin; display_name = "Reader $runToken"; password = $readerPassword; active = $true; role_ids = @($roleId) } $adminToken
  Check ($reader.Status -eq 201) 'user is created with the limited role'

  $readerSession = Invoke-Api POST '/v1/auth/login' @{ login = $readerLogin; password = $readerPassword }
  Check ($readerSession.Status -eq 200) 'limited user can sign in'
  $readerToken = $readerSession.Body.token

  $readerList = Invoke-Api GET '/v1/customers' $null $readerToken
  Check ($readerList.Status -eq 200) 'customers.read permits listing'
  $readerCreate = Invoke-Api POST '/v1/customers' @{ name = 'Denied'; email = "denied.$runToken@example.test" } $readerToken
  Check ($readerCreate.Status -eq 403) 'missing customers.write is denied with 403'
  $readerUsers = Invoke-Api GET '/v1/users' $null $readerToken
  Check ($readerUsers.Status -eq 403) 'missing users.manage is denied with 403'
  $readerAudit = Invoke-Api GET '/v1/audit-logs' $null $readerToken
  Check ($readerAudit.Status -eq 403) 'missing audit.read is denied with 403'

  $refusedRole = Invoke-Api POST '/v1/roles' @{ code = 'root'; display_name = 'Root'; permissions = @('customers.read') } $readerToken
  Check ($refusedRole.Status -eq 403) 'role management is denied to the limited user'

  # ------------------------------------------------------------- audit, logs, dashboard
  $audit = Invoke-Api GET '/v1/audit-logs?page=1&page_size=10&sort=-occurred_at' $null $adminToken
  Check ($audit.Status -eq 200 -and $audit.Body.total -gt 0) 'audit log records the session activity'
  $auditActions = @($audit.Body.items | ForEach-Object { $_.action })
  Check ($auditActions.Count -gt 0 -and $auditActions[0]) 'audit rows carry an action code'

  $logs = Invoke-Api GET '/v1/system-logs?page=1&page_size=20&sort=-occurred_at' $null $adminToken
  Check ($logs.Status -eq 200 -and $logs.Body.total -ge 1) 'technical log is queryable'
  $startup = @($logs.Body.items | Where-Object { $_.event_name -eq 'server.starting' })
  Check ($startup.Count -ge 1) 'server.starting lifecycle row is present'

  $oversized = 'x' * 400
  $oversizedLogin = Invoke-Api POST '/v1/auth/login' @{ login = $oversized; password = 'not-a-real-password' }
  Check ($oversizedLogin.Status -eq 401) 'oversized login is rejected as credentials, not as a storage error'

  $dashboard = Invoke-Api GET '/v1/dashboard' $null $adminToken
  Check ($dashboard.Status -eq 200 -and $dashboard.Body.customers -ge 3 -and $dashboard.Body.users -ge 2) 'dashboard counts are populated'

  # ------------------------------------------------------------- preferences round trip
  $defaults = Invoke-Api GET '/v1/settings/preferences' $null $adminToken
  Check ($defaults.Status -eq 200 -and $defaults.Body.theme_mode -eq 'light' -and $defaults.Body.palette -eq 'sage-green') 'preferences default to light/sage-green'
  $saved = Invoke-Api PUT '/v1/settings/preferences' @{ theme_mode = 'dark'; palette = 'ocean-blue' } $adminToken
  Check ($saved.Status -eq 200 -and $saved.Body.theme_mode -eq 'dark' -and $saved.Body.palette -eq 'ocean-blue') 'preferences persist dark/ocean-blue'
  $reloaded = Invoke-Api GET '/v1/settings/preferences' $null $adminToken
  Check ($reloaded.Body.theme_mode -eq 'dark' -and $reloaded.Body.palette -eq 'ocean-blue') 'preferences survive a new request'
  $styleLight = Invoke-Api PUT '/v1/settings/preferences' @{ theme_mode = 'light'; palette = 'windows-modern' } $adminToken
  Check ($styleLight.Status -eq 200 -and $styleLight.Body.palette -eq 'windows-modern') 'Windows Modern style preference is accepted'
  $styleDark = Invoke-Api PUT '/v1/settings/preferences' @{ theme_mode = 'dark'; palette = 'glow' } $adminToken
  Check ($styleDark.Status -eq 200 -and $styleDark.Body.palette -eq 'glow') 'Glow style preference is accepted'
  $badPalette = Invoke-Api PUT '/v1/settings/preferences' @{ theme_mode = 'dark'; palette = 'not-a-palette' } $adminToken
  Check ($badPalette.Status -eq 422) 'unknown palette is rejected with 422'

  # ------------------------------------------------------------- logout
  $logout = Invoke-Api POST '/v1/auth/logout' @{} $adminToken
  Check ($logout.Status -eq 204) 'logout returns 204'
  $afterLogout = Invoke-Api GET '/v1/auth/me' $null $adminToken
  Check ($afterLogout.Status -eq 401) 'revoked token is rejected with 401'

  # ------------------------------------------------------------- desktop launch
  if (-not $SkipDesktop) {
    $env:BLUEPRINT_API_URL = $script:Base
    $desktopProcess = Start-Process -FilePath $DesktopExe -PassThru
    $script:Cleanup.Add({ if ($script:desktopProcess -and -not $script:desktopProcess.HasExited) { Stop-Process -Id $script:desktopProcess.Id -Force -ErrorAction SilentlyContinue } })
    Start-Sleep -Seconds 4
    $desktopProcess.Refresh()
    Check (-not $desktopProcess.HasExited) 'desktop executable starts and stays running'
  } else {
    Write-Output 'SKIP desktop launch check (-SkipDesktop)'
  }

  # ------------------------------------------------------------- verdict
  if ($script:Failures -gt 0) {
    throw "$($script:Failures) integration assertion(s) failed."
  }
  Write-Output "INTEGRATION PASS: $($script:Results.Count) assertions, disposable database $dbPath"
} finally {
  foreach ($action in $script:Cleanup) { try { & $action } catch { } }
  if ($apiProcess -and -not $apiProcess.HasExited) { Stop-Process -Id $apiProcess.Id -Force -ErrorAction SilentlyContinue }
  if ($desktopProcess -and -not $desktopProcess.HasExited) { Stop-Process -Id $desktopProcess.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Milliseconds 500
  if (-not $KeepDatabase) {
    for ($attempt = 0; $attempt -lt 10; $attempt++) {
      try { Remove-Item -LiteralPath $dbPath -Force -ErrorAction Stop; break }
      catch { Start-Sleep -Milliseconds 500 }
    }
    if (Test-Path -LiteralPath $dbPath) { Write-Output "WARN: could not remove disposable database $dbPath" }
    Remove-Item -LiteralPath $apiOut, $apiErr -Force -ErrorAction SilentlyContinue
  } else {
    Write-Output "Disposable database kept at $dbPath"
  }
}
