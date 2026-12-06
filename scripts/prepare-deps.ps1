param([switch]$DryRun)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$target = Join-Path $root 'build\deps'
foreach ($name in @('dext','trysil')) {
    $lock = Get-Content (Join-Path $root "dependencies\$name.lock.json") -Raw | ConvertFrom-Json
    $dest = Join-Path $target $name
    Write-Host "${name}: $($lock.tag) $($lock.commit) -> $dest"
    if ($DryRun) { continue }
    if (-not (Test-Path (Join-Path $dest '.git'))) {
        if (Test-Path $dest) { throw "Destination exists but is not a Git clone: $dest" }
        New-Item -ItemType Directory -Force $target | Out-Null
        & git clone --quiet --branch $lock.tag --depth 1 $lock.source $dest
        if ($LASTEXITCODE -ne 0) { throw "Git clone failed: $name" }
    }
    $actual = (& git -C $dest rev-parse HEAD).Trim()
    if ($LASTEXITCODE -ne 0 -or $actual -ne $lock.commit) { throw "$name checkout commit mismatch. Expected $($lock.commit); got $actual" }
    $dirty = & git -C $dest status --porcelain --untracked-files=no
    if ($LASTEXITCODE -ne 0 -or $dirty) { throw "$name tracked files modified, refusing to continue" }
}
Write-Host 'Dext and Trysil checked against pinned commits. Firebird Embedded must be prepared separately from its locked official zip, after checksum verification.'
Write-Host 'Rhema VCL is installed from its own release tag (v0.1.2); its sources are never copied into this repository.'
