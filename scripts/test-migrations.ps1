param([Parameter(Mandatory=$true)][string]$FirebirdRoot)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path $root ('build\database-tests\migration-' + [guid]::NewGuid().ToString())
New-Item -ItemType Directory -Force $fixture | Out-Null
$database = Join-Path $fixture 'test.fdb'
$migrations = Join-Path $fixture 'migrations'
New-Item -ItemType Directory $migrations | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'database\migrations\001_initial.sql') -Destination $migrations
$runner = Join-Path $PSScriptRoot 'migrate-test-db.ps1'
& $runner -FirebirdRoot $FirebirdRoot -Database $database -MigrationsPath $migrations -Create
& $runner -FirebirdRoot $FirebirdRoot -Database $database -MigrationsPath $migrations
Write-Output 'PASS fresh schema and idempotent replay'
Add-Content -LiteralPath (Join-Path $migrations '001_initial.sql') -Value '-- changed'
$rejected = $false
try { & $runner -FirebirdRoot $FirebirdRoot -Database $database -MigrationsPath $migrations }
catch { if ($_.Exception.Message -notlike '*checksum mismatch*') { throw }; $rejected = $true }
if (-not $rejected) { throw 'Changed migration accepted' }
Write-Output 'PASS checksum mismatch rejected'
Copy-Item -LiteralPath (Join-Path $root 'database\migrations\001_initial.sql') -Destination $migrations -Force
'CREATE TABLE SHOULD_ROLLBACK (ID INTEGER); INVALID SQL;' | Set-Content (Join-Path $migrations '002_failure.sql') -Encoding ascii
$rejected = $false
try { & $runner -FirebirdRoot $FirebirdRoot -Database $database -MigrationsPath $migrations }
catch { if ($_.Exception.Message -notlike '*isql*') { throw }; $rejected = $true }
if (-not $rejected) { throw 'Invalid SQL accepted' }
# Retrying valid SQL with the same table proves failed DDL was rolled back.
'CREATE TABLE SHOULD_ROLLBACK (ID INTEGER);' | Set-Content (Join-Path $migrations '002_failure.sql') -Encoding ascii
& $runner -FirebirdRoot $FirebirdRoot -Database $database -MigrationsPath $migrations
Write-Output 'PASS failed migration rolls back schema and ledger'
$rejected = $false
try { & $runner -FirebirdRoot $FirebirdRoot -Database $database -MigrationsPath $migrations -Create }
catch { if ($_.Exception.Message -notlike '*existing database*') { throw }; $rejected = $true }
if (-not $rejected) { throw 'Existing database overwritten' }
Write-Output 'PASS existing database creation refused'
$rejected = $false
try { & $runner -FirebirdRoot $FirebirdRoot -Database (Join-Path $root 'outside.fdb') -Create }
catch { if ($_.Exception.Message -notlike '*Only disposable*') { throw }; $rejected = $true }
if (-not $rejected) { throw 'Database outside disposable root accepted' }
Write-Output 'PASS non-disposable path rejected'
Write-Output 'Migration tests: 5 passed, 0 failed; artifacts retained under build/database-tests'
