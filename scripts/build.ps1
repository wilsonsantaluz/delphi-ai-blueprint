param(
  [ValidateSet('CoreTests','PersistenceTests','ApiTests','DesktopTests','HealthApi','Desktop','Packages','All')][string]$Target = 'CoreTests',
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
function BuildProject([string]$path, [string]$extra = '') {
  $command = "call `"$rsvars`" && msbuild `"$path`" /t:Build /p:Config=Release /p:Platform=Win32 /v:minimal /nologo $extra"
  & cmd.exe /d /s /c $command
  if ($LASTEXITCODE -ne 0) { throw "Delphi build failed: $path" }
}
$testProject = Join-Path $root 'tests\delphi\Blueprint.Tests.dproj'
$apiProject = Join-Path $root 'src\api\Blueprint.Api.Server.dproj'
$desktopProject = Join-Path $root 'src\desktop\Blueprint.Desktop.dproj'
if ($Target -in @('CoreTests','All')) { BuildProject $testProject }
if ($Target -in @('PersistenceTests','All')) { BuildProject (Join-Path $root 'tests\delphi\Blueprint.Persistence.Tests.dproj') }
if ($Target -in @('ApiTests','HealthApi','All')) {
  if (-not (Test-Path (Join-Path $root 'build\deps\dext\Sources\Core\Dext.pas'))) {
    throw 'Pinned Dext sources unavailable. Run scripts/prepare-deps.ps1 first.'
  }
}
if ($Target -in @('ApiTests','All')) { BuildProject (Join-Path $root 'tests\delphi\Blueprint.Api.Tests.dproj') }
if ($Target -in @('HealthApi','All')) { BuildProject $apiProject }
if ($Target -in @('Desktop','DesktopTests','All')) {
  if (-not $RhemaVclRoot -or -not (Test-Path (Join-Path $RhemaVclRoot 'source\RhemaVCL.Controls.pas'))) { throw 'Rhema VCL source checkout missing. Set -RhemaVclRoot (v0.1.2).' }
  $env:RHEMA_VCL_ROOT = (Resolve-Path -LiteralPath $RhemaVclRoot).Path
}
if ($Target -in @('DesktopTests','All')) { BuildProject (Join-Path $root 'tests\delphi\Blueprint.Desktop.Tests.dproj') }
if ($Target -in @('Desktop','All')) { BuildProject $desktopProject }
if ($Target -in @('Packages','All')) {
  # Design-time packages (TBlueprintNavButton). They require RhemaVCLR.dcp from
  # the Rhema v0.1.2 IDE installation; the outputs are redirected to the repo so a
  # headless build never touches the IDE's public Bpl/Dcp folders.
  $ideDcp = Join-Path $env:PUBLIC 'Documents\Embarcadero\Studio\37.0\Dcp'
  if (-not (Test-Path (Join-Path $ideDcp 'RhemaVCLR.dcp'))) { throw "RhemaVCLR.dcp not found in $ideDcp. Install the Rhema VCL v0.1.2 packages first." }
  $bpl = Join-Path $root 'build\Win32\bpl'
  $dcp = Join-Path $root 'build\Win32\dcp'
  New-Item -ItemType Directory -Force $bpl, $dcp | Out-Null
  $props = "/p:DCC_BplOutput=`"$bpl`" /p:DCC_DcpOutput=`"$dcp`" /p:DCC_UnitSearchPath=`"$dcp;$ideDcp;..\src\desktop\Core`""
  BuildProject (Join-Path $root 'packages\BlueprintDesktopR.dproj') $props
  BuildProject (Join-Path $root 'packages\BlueprintDesktopD.dproj') $props
}
if ($Run) {
  if ($Target -notin @('CoreTests','PersistenceTests','ApiTests','DesktopTests','All')) { throw '-Run supports CoreTests, PersistenceTests, ApiTests and DesktopTests.' }
  $test = Join-Path $root 'build\Win32\bin\Blueprint.Tests.exe'
  if ($Target -eq 'PersistenceTests') { $test = Join-Path $root 'build\Win32\bin\Blueprint.Persistence.Tests.exe' }
  if ($Target -eq 'ApiTests') { $test = Join-Path $root 'build\Win32\bin\Blueprint.Api.Tests.exe' }
  if ($Target -eq 'DesktopTests') { $test = Join-Path $root 'build\Win32\bin\Blueprint.Desktop.Tests.exe' }
  if (-not (Test-Path $test)) { throw "Expected tests executable missing: $test" }
  # The runners set ReportMemoryLeaksOnShutdown; a console process writes the
  # report to stderr after ExitCode is fixed, so stderr is captured and checked.
  $stderr = Join-Path ([IO.Path]::GetTempPath()) ("blueprint-tests-{0}.err" -f $PID)
  & cmd.exe /d /c "`"$test`" 2>`"$stderr`""
  $exit = $LASTEXITCODE
  $errText = if (Test-Path $stderr) { Get-Content -Raw $stderr } else { '' }
  Remove-Item -LiteralPath $stderr -ErrorAction SilentlyContinue
  if ($errText) { Write-Host $errText }
  if ($exit -ne 0) { throw "DUnitX tests failed: $exit" }
  if ($errText -match 'Unexpected Memory Leak') { throw 'Memory leak reported at test-runner shutdown.' }
}
Write-Host "Completed requested build target: $Target. No GUI/IDE verification implied."
