param(
  [Parameter(Mandatory=$true)][string]$FirebirdRoot,
  [Parameter(Mandatory=$true)][string]$Database,
  # Resolved below: $PSScriptRoot is empty inside param defaults on PowerShell 5.1.
  [string]$MigrationsPath,
  # Databases stay inside the workspace build tree, never in a user data area.
  [string]$DatabaseRoot,
  [switch]$Create
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
if (-not $MigrationsPath) { $MigrationsPath = Join-Path $root 'database\migrations' }
$isql = Join-Path $FirebirdRoot 'isql.exe'
if (-not (Test-Path -LiteralPath $isql)) { throw 'Verified Firebird isql.exe required' }
# This development runner is intentionally confined to disposable workspace DBs.
$buildRoot = [IO.Path]::GetFullPath((Join-Path $root 'build')) + [IO.Path]::DirectorySeparatorChar
$dbRoot = if ($DatabaseRoot) { $DatabaseRoot } else { Join-Path $root 'build\database-tests' }
$allowed = [IO.Path]::GetFullPath($dbRoot) + [IO.Path]::DirectorySeparatorChar
if (-not $allowed.StartsWith($buildRoot, [StringComparison]::OrdinalIgnoreCase)) {
  throw 'Database root must stay inside the workspace build directory'
}
$db = [IO.Path]::GetFullPath($Database)
if (-not $db.StartsWith($allowed, [StringComparison]::OrdinalIgnoreCase) -or $db.Contains("'")) {
  throw "Only disposable databases under $dbRoot are allowed"
}
New-Item -ItemType Directory -Force $allowed | Out-Null
function InvokeSql([string]$sql, [switch]$Connect) {
  $inputFile = Join-Path $allowed ([guid]::NewGuid().ToString() + '.sql')
  try {
    [IO.File]::WriteAllText($inputFile, $sql, (New-Object Text.UTF8Encoding($false)))
    $arguments = @('-bail', '-q', '-user', 'SYSDBA', '-charset', 'UTF8', '-i', $inputFile)
    if ($Connect) { $arguments += $db }
    $ErrorActionPreference = 'Continue'
    $output = & $isql @arguments 2>&1
    $isqlExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($isqlExit -ne 0) { throw "isql failed: $output" }
    return ($output -join "`n")
  } finally { Remove-Item -LiteralPath $inputFile -ErrorAction SilentlyContinue }
}
if ($Create) {
  if (Test-Path -LiteralPath $db) { throw 'Refusing to create over an existing database' }
  InvokeSql "CREATE DATABASE '$db' USER 'SYSDBA' DEFAULT CHARACTER SET UTF8;`nCREATE TABLE BLUEPRINT_MIGRATIONS (VERSION_NO INTEGER NOT NULL PRIMARY KEY, FILE_NAME VARCHAR(128) NOT NULL, SHA256 CHAR(64) NOT NULL, APPLIED_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL);`nCOMMIT;" | Out-Null
} elseif (-not (Test-Path -LiteralPath $db)) { throw 'Database missing; use -Create for a new disposable database' }
$files = @(Get-ChildItem -LiteralPath $MigrationsPath -Filter '*.sql' | Sort-Object Name)
if ($files.Count -eq 0) { throw 'No migrations found' }
$seen = @{}
foreach ($file in $files) {
  if ($file.Name -notmatch '^(\d+)_[a-zA-Z0-9_]+\.sql$') { throw "Invalid migration name: $($file.Name)" }
  $version = [int]$Matches[1]
  if ($seen.ContainsKey($version)) { throw "Duplicate migration version: $version" }
  $seen[$version] = $true
  $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
  $prior = InvokeSql "SET HEADING OFF;`nSELECT SHA256 FROM BLUEPRINT_MIGRATIONS WHERE VERSION_NO = $version;" -Connect
  if ($prior.Trim()) {
    if ($prior.Trim() -ne $hash) { throw "Migration checksum mismatch: $($file.Name)" }
    Write-Output "UNCHANGED $($file.Name) $hash"
    continue
  }
  $newer = InvokeSql "SET HEADING OFF;`nSELECT COUNT(*) FROM BLUEPRINT_MIGRATIONS WHERE VERSION_NO > $version;" -Connect
  if ([int]$newer.Trim() -gt 0) { throw 'Out-of-order migration refused' }
  $sql = [IO.File]::ReadAllText($file.FullName)
  # isql otherwise commits on exit; keep schema and ledger in one transaction.
  $sql = [regex]::Replace($sql, '(?im)^\s*COMMIT\s*;\s*$', '')
  if ($sql -match '(?im)^\s*(COMMIT|ROLLBACK|CONNECT|CREATE\s+DATABASE|SET\s+AUTODDL)\b') { throw 'Migration contains forbidden transaction/connection control' }
  InvokeSql "SET AUTODDL OFF;`n$sql`nINSERT INTO BLUEPRINT_MIGRATIONS (VERSION_NO, FILE_NAME, SHA256) VALUES ($version, '$($file.Name)', '$hash');`nCOMMIT;" -Connect | Out-Null
  Write-Output "APPLIED $($file.Name) $hash"
}
$appliedCount = InvokeSql "SET HEADING OFF;`nSELECT COUNT(*) FROM BLUEPRINT_MIGRATIONS;" -Connect
if ([int]$appliedCount.Trim() -ne $files.Count) { throw 'Database contains unknown migrations' }
Write-Output "Migration verification complete: $db"
