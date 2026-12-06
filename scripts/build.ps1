param(
  [ValidateSet('CoreTests','PersistenceTests','HealthApi','Desktop','All')][string]$Target = 'CoreTests',
  [string]$DelphiRoot = $env:DELPHI_ROOT,
  [string]$RhemaVclRoot = $env:RHEMA_VCL_ROOT,
  [switch]$Run
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
if (-not $DelphiRoot) {
  foreach ($k in @('HKCU:\Software\Embarcadero\BDS\37.0','HKLM:\SOFTWARE\WOW6432Node\Embarcadero\BDS\37.0')) {
    if (Test-Path $k) { $DelphiRoot = (Get-ItemProperty $k).RootDir; break }
  }
}
if (-not $DelphiRoot -or -not (Test-Path (Join-Path $DelphiRoot 'bin\dcc32.exe'))) {
  throw 'Delphi 13 dcc32 not found. Pass -DelphiRoot.'
}
$rsvars = Join-Path $DelphiRoot 'bin\rsvars.bat'
function BuildProject([string]$path) {
  $command = "call `"$rsvars`" && msbuild `"$path`" /t:Build /p:Config=Release /p:Platform=Win32 /v:minimal /nologo"
  & cmd.exe /d /s /c $command
  if ($LASTEXITCODE -ne 0) { throw "Delphi build failed: $path" }
}
$testProject = Join-Path $root 'tests\delphi\Blueprint.Tests.dproj'
$apiProject = Join-Path $root 'src\api\Blueprint.Api.Server.dproj'
$desktopProject = Join-Path $root 'src\desktop\Blueprint.Desktop.dproj'
if ($Target -in @('CoreTests','All')) { BuildProject $testProject }
if ($Target -in @('PersistenceTests','All')) { BuildProject (Join-Path $root 'tests\delphi\Blueprint.Persistence.Tests.dproj') }
if ($Target -in @('HealthApi','All')) {
  if (-not (Test-Path (Join-Path $root 'build\deps\dext\Sources\Core\Dext.pas'))) {
    throw 'Pinned Dext sources unavailable. Run scripts/prepare-deps.ps1 first.'
  }
  BuildProject $apiProject
}
if ($Target -in @('Desktop','All')) {
  if (-not $RhemaVclRoot -or -not (Test-Path (Join-Path $RhemaVclRoot 'source\RhemaVCL.Controls.pas'))) { throw 'Rhema VCL source checkout missing. Set -RhemaVclRoot (v0.1.2).' }
  $env:RHEMA_VCL_ROOT = (Resolve-Path -LiteralPath $RhemaVclRoot).Path
  BuildProject $desktopProject
}
if ($Run) {
  if ($Target -notin @('CoreTests','PersistenceTests','All')) { throw '-Run supports CoreTests and PersistenceTests.' }
  $test = Join-Path $root 'build\Win32\bin\Blueprint.Tests.exe'
  if ($Target -eq 'PersistenceTests') { $test = Join-Path $root 'build\Win32\bin\Blueprint.Persistence.Tests.exe' }
  if (-not (Test-Path $test)) { throw "Expected tests executable missing: $test" }
  & $test
  if ($LASTEXITCODE -ne 0) { throw "DUnitX tests failed: $LASTEXITCODE" }
}
Write-Host "Completed requested build target: $Target. No GUI/IDE verification implied."
