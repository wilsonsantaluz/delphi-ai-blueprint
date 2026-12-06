param(
  [string]$FirebirdRoot = '',
  [string]$Database = '',
  [string]$ApiExe = '',
  [string]$DesktopExe = '',
  [int]$Port = 8080
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
if (-not $FirebirdRoot) { $FirebirdRoot = Join-Path $root 'build\firebird-5.0.4-x86' }
if (-not $Database) { $Database = Join-Path $root 'build\demo\blueprint-demo.fdb' }
if (-not $ApiExe) { $ApiExe = Join-Path $root 'build\Win32\bin\Blueprint.Api.Server.exe' }
if (-not $DesktopExe) { $DesktopExe = Join-Path $root 'build\Win32\bin\Blueprint.Desktop.exe' }

foreach ($path in @($ApiExe, $DesktopExe)) {
  if (-not (Test-Path -LiteralPath $path)) {
    throw "Missing executable: $path. Build it with scripts/build.ps1 -Target All -RhemaVclRoot <checkout>."
  }
}
if (-not (Test-Path -LiteralPath $Database)) {
  throw "Demo database missing: $Database. Run scripts/bootstrap-demo.ps1 first."
}
$fbclient = Join-Path $FirebirdRoot 'fbclient.dll'
if (-not (Test-Path -LiteralPath $fbclient)) {
  throw "Firebird runtime missing at $FirebirdRoot. Run scripts/prepare-deps.ps1 first."
}
if (Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction SilentlyContinue) {
  throw "Port $Port is already in use. Stop the other server or pass -Port."
}

$logDir = Join-Path $root 'build\demo'
New-Item -ItemType Directory -Force $logDir | Out-Null
$outLog = Join-Path $logDir 'api.out.log'
$errLog = Join-Path $logDir 'api.err.log'
foreach ($log in @($outLog, $errLog)) {
  if (Test-Path -LiteralPath $log) { Clear-Content -LiteralPath $log }
}
$env:BLUEPRINT_DB = $Database
$env:BLUEPRINT_FB_CLIENT = $fbclient

$api = $null
try {
  Write-Output "Starting API on http://127.0.0.1:$Port ..."
  $api = Start-Process -FilePath $ApiExe -ArgumentList "$Port" -PassThru -NoNewWindow `
    -RedirectStandardOutput $outLog -RedirectStandardError $errLog
  $healthy = $false
  for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Milliseconds 500
    if ($api.HasExited) { break }
    try {
      $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/health" -UseBasicParsing -TimeoutSec 2
      if ($response.StatusCode -eq 200) { $healthy = $true; break }
    } catch { }
  }
  if (-not $healthy) {
    $details = if (Test-Path -LiteralPath $errLog) { Get-Content -LiteralPath $errLog -Raw } else { '' }
    throw "API did not become healthy. See $errLog. $details"
  }

  $env:BLUEPRINT_API_URL = "http://127.0.0.1:$Port"
  Write-Output 'Starting desktop...'
  $desktop = Start-Process -FilePath $DesktopExe -PassThru
  $desktop.WaitForExit()
  Write-Output "Desktop exited with code $($desktop.ExitCode)."
} finally {
  if ($api -and -not $api.HasExited) {
    Write-Output 'Stopping API...'
    # The server is a console process; the launcher stops it explicitly. The
    # banner is flushed by the server so the redirected log survives this.
    $api.CloseMainWindow() | Out-Null
    if (-not $api.WaitForExit(3000)) {
      Stop-Process -Id $api.Id -Force -ErrorAction SilentlyContinue
    }
  }
  Remove-Item Env:BLUEPRINT_API_URL -ErrorAction SilentlyContinue
}
