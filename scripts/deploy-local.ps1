# Local test deployment: builds, assembles a self-contained folder, creates a
# seeded database and a "test" / "test" administrator.
# LOCAL TESTING ONLY: never use these credentials with real data.
param(
  [string]$RhemaVclRoot = '',
  [string]$Target = '',
  [switch]$SkipBuild,
  [switch]$Reset,
  [switch]$Run,
  [int]$Port = 8095
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$buildRoot = Join-Path $root 'build'
if (-not $Target) { $Target = Join-Path $buildRoot 'deploy' }
$Target = [IO.Path]::GetFullPath($Target)
# The migration runner only accepts databases inside the workspace build tree.
if (-not $Target.StartsWith($buildRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
  throw "Target must stay inside $buildRoot"
}

if (-not $SkipBuild) {
  # Default: RHEMA_VCL_ROOT, else the rhema-vcl checkout next to this repository.
  if (-not $RhemaVclRoot) { $RhemaVclRoot = $env:RHEMA_VCL_ROOT }
  if (-not $RhemaVclRoot) {
    $sibling = Join-Path (Split-Path -Parent $root) 'rhema-vcl'
    if (Test-Path -LiteralPath $sibling) { $RhemaVclRoot = $sibling }
  }
  if (-not $RhemaVclRoot) { throw 'Pass -RhemaVclRoot <checkout>, or -SkipBuild to deploy existing executables.' }
  foreach ($t in @('HealthApi', 'Desktop')) {
    & (Join-Path $PSScriptRoot 'build.ps1') -Target $t -RhemaVclRoot $RhemaVclRoot
  }
}

$firebirdSource = Join-Path $buildRoot 'firebird-5.0.4-x86'
if (-not (Test-Path -LiteralPath (Join-Path $firebirdSource 'isql.exe'))) {
  throw 'Firebird runtime missing. Run scripts/prepare-deps.ps1 first.'
}
$bin = Join-Path $Target 'bin'
$firebird = Join-Path $Target 'firebird'
$data = Join-Path $Target 'data'
$scripts = Join-Path $Target 'scripts'
New-Item -ItemType Directory -Force $bin, $firebird, $data, $scripts | Out-Null
foreach ($exe in @('Blueprint.Api.Server.exe', 'Blueprint.Desktop.exe')) {
  Copy-Item -LiteralPath (Join-Path $buildRoot "Win32\bin\$exe") -Destination $bin -Force
}
Copy-Item -Path (Join-Path $firebirdSource '*') -Destination $firebird -Recurse -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'run-demo.ps1') -Destination $scripts -Force

$database = Join-Path $data 'blueprint.fdb'
if ($Reset -and (Test-Path -LiteralPath $database)) { Remove-Item -LiteralPath $database }
$api = Join-Path $bin 'Blueprint.Api.Server.exe'
$isql = Join-Path $firebird 'isql.exe'

function Invoke-Isql([string]$sql) {
  $inputFile = Join-Path $data ([guid]::NewGuid().ToString() + '.sql')
  try {
    [IO.File]::WriteAllText($inputFile, $sql, (New-Object Text.UTF8Encoding($false)))
    $ErrorActionPreference = 'Continue'
    $output = & $isql -bail -q -user SYSDBA -charset UTF8 -i $inputFile $database 2>&1
    $exit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($exit -ne 0) { throw "isql failed: $($output -join "`n")" }
    return ($output -join "`n").Trim()
  } finally { Remove-Item -LiteralPath $inputFile -ErrorAction SilentlyContinue }
}

$env:BLUEPRINT_ADMIN_PASSWORD = 'test'
try {
  # Creates the database, applies migrations, seeds fictional data and
  # bootstraps the "test" account when the database has no user yet.
  & (Join-Path $PSScriptRoot 'bootstrap-demo.ps1') -FirebirdRoot $firebird `
    -Database $database -ApiExe $api -AdminLogin 'test'
} finally {
  Remove-Item Env:BLUEPRINT_ADMIN_PASSWORD -ErrorAction SilentlyContinue
}
if ([int](Invoke-Isql "SET HEADING OFF;`nSELECT COUNT(*) FROM USER_ACCOUNTS WHERE LOGIN = 'test';") -ne 1) {
  throw "This database has no 'test' user. Run again with -Reset to recreate it."
}

# The deployed launcher hands over to the repository one (build, then run).
# No "call": cmd stops reading this file, which the deploy rewrites.
$launcher = "@echo off`r`n`"$(Join-Path $root 'iniciar.cmd')`" %*`r`n"
[IO.File]::WriteAllText((Join-Path $Target 'iniciar.cmd'), $launcher, [Text.Encoding]::Default)

Write-Output ''
Write-Output "Deploy ready: $Target"
Write-Output "  Build and start: $(Join-Path $root 'iniciar.cmd')"
Write-Output '  Login: test   Password: test   (local testing only)'

if ($Run) {
  & (Join-Path $scripts 'run-demo.ps1') -FirebirdRoot $firebird -Database $database `
    -ApiExe $api -DesktopExe (Join-Path $bin 'Blueprint.Desktop.exe') `
    -LogDir (Join-Path $Target 'logs') -Port $Port
}
