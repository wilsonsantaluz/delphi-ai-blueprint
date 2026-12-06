param(
  [string]$FirebirdRoot = '',
  [string]$Database = '',
  [string]$ApiExe = '',
  [string]$AdminLogin = '',
  [switch]$NoSeed
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
if (-not $FirebirdRoot) { $FirebirdRoot = Join-Path $root 'build\firebird-5.0.4-x86' }
if (-not $Database) { $Database = Join-Path $root 'build\demo\blueprint-demo.fdb' }
if (-not $ApiExe) { $ApiExe = Join-Path $root 'build\Win32\bin\Blueprint.Api.Server.exe' }

$isql = Join-Path $FirebirdRoot 'isql.exe'
$fbclient = Join-Path $FirebirdRoot 'fbclient.dll'
if (-not (Test-Path -LiteralPath $isql) -or -not (Test-Path -LiteralPath $fbclient)) {
  throw "Firebird runtime missing at $FirebirdRoot. Run scripts/prepare-deps.ps1 first."
}
if (-not (Test-Path -LiteralPath $ApiExe)) {
  throw "API executable missing at $ApiExe. Build it with scripts/build.ps1 -Target HealthApi."
}
$Database = [IO.Path]::GetFullPath($Database)
$DatabaseRoot = Split-Path -Parent $Database

function Invoke-Isql([string]$sql, [switch]$Connect) {
  $inputFile = Join-Path $DatabaseRoot ([guid]::NewGuid().ToString() + '.sql')
  [IO.File]::WriteAllText($inputFile, $sql, (New-Object Text.UTF8Encoding($false)))
  try {
    $arguments = @('-bail', '-q', '-user', 'SYSDBA', '-charset', 'UTF8', '-i', $inputFile)
    if ($Connect) { $arguments += $Database }
    $ErrorActionPreference = 'Continue'
    $output = & $isql @arguments 2>&1
    $exit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($exit -ne 0) { throw "isql failed: $($output -join "`n")" }
    return ($output -join "`n")
  } finally { Remove-Item -LiteralPath $inputFile -ErrorAction SilentlyContinue }
}

# 1. Create the disposable demo database when absent, then apply every migration
#    with checksum verification (idempotent on later runs).
$migrate = Join-Path $PSScriptRoot 'migrate-test-db.ps1'
$create = -not (Test-Path -LiteralPath $Database)
if ($create) {
  Write-Output "Creating demo database: $Database"
  & $migrate -FirebirdRoot $FirebirdRoot -Database $Database -DatabaseRoot $DatabaseRoot -Create
} else {
  Write-Output "Verifying migrations on existing demo database: $Database"
  & $migrate -FirebirdRoot $FirebirdRoot -Database $Database -DatabaseRoot $DatabaseRoot
}

# 2. Seed fictional demonstration data. Customers are only inserted when the
#    table is empty; the role seed is idempotent.
if (-not $NoSeed) {
  $customerCount = Invoke-Isql "SET HEADING OFF;`nSELECT COUNT(*) FROM CUSTOMERS;`n" -Connect
  if ([int]$customerCount.Trim() -eq 0) {
    foreach ($name in @('001_fictional_customers.sql', '002_demo_data.sql')) {
      $path = Join-Path $root "database\seeds\$name"
      if (-not (Test-Path -LiteralPath $path)) { throw "Seed file missing: $path" }
      Invoke-Isql ([IO.File]::ReadAllText($path)) -Connect | Out-Null
      Write-Output "SEEDED $name"
    }
  } else {
    Write-Output "Customers already present; demonstration seed skipped."
  }
}

# 3. Bootstrap the first administrator from operator-supplied credentials.
#    There are no fixed credentials in this repository.
$userCount = Invoke-Isql "SET HEADING OFF;`nSELECT COUNT(*) FROM USER_ACCOUNTS;`n" -Connect
if ([int]$userCount.Trim() -ne 0) {
  Write-Output "Administrator already exists; bootstrap skipped."
} else {
  if (-not $AdminLogin) { $AdminLogin = Read-Host 'Administrator login' }
  $AdminLogin = $AdminLogin.Trim()
  if (-not $AdminLogin) { throw 'Administrator login is required.' }
  # Automation may supply the secret through the same environment variable the
  # server bootstrap reads. Interactive use prompts twice instead.
  if ($env:BLUEPRINT_ADMIN_PASSWORD) {
    $password = $env:BLUEPRINT_ADMIN_PASSWORD
    if ($password.Length -lt 12) { throw 'Bootstrap password must have at least 12 characters.' }
  } else {
    $first = Read-Host 'Administrator password (minimum 12 characters)' -AsSecureString
    $second = Read-Host 'Repeat the password' -AsSecureString
    $bstr1 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($first)
    $bstr2 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($second)
    try {
      $password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr1)
      $repeat = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr2)
    } finally {
      [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr1)
      [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr2)
    }
    if ($password -ne $repeat) { throw 'Passwords do not match.' }
    if ($password.Length -lt 12) { throw 'Bootstrap password must have at least 12 characters.' }
  }
  $env:BLUEPRINT_DB = $Database
  $env:BLUEPRINT_FB_CLIENT = $fbclient
  $env:BLUEPRINT_ADMIN_LOGIN = $AdminLogin
  $env:BLUEPRINT_ADMIN_PASSWORD = $password
  try {
    & $ApiExe --bootstrap
    if ($LASTEXITCODE -ne 0) { throw "Administrator bootstrap failed (exit $LASTEXITCODE)." }
  } finally {
    Remove-Item Env:BLUEPRINT_ADMIN_PASSWORD -ErrorAction SilentlyContinue
    Remove-Item Env:BLUEPRINT_ADMIN_LOGIN -ErrorAction SilentlyContinue
    $password = $null
  }
}

Write-Output ''
Write-Output 'Demo database ready.'
Write-Output "  BLUEPRINT_DB=$Database"
Write-Output "  BLUEPRINT_FB_CLIENT=$fbclient"
Write-Output 'Start the demo with: powershell -NoProfile -File scripts/run-demo.ps1'
Write-Output "Sign in with the administrator login you just chose."
