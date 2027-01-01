param(
    [string]$Model = 'V2405A',
    [int]$TimeoutSec = 15,
    [string]$Fallback = '',
    [switch]$Install,
    [string]$Apk = '',
    [switch]$Launch,
    [string]$Package = 'ru.yazykoved.yazykoved_mobile',
    [string]$Activity = '.MainActivity',
    [string]$Shell = '',
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'

function Resolve-Adb {
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidate = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
    if (Test-Path $candidate) { return $candidate }
    throw 'adb.exe not found in PATH or LOCALAPPDATA\Android\Sdk\platform-tools.'
}

function Sync-UserEnvTarget {
    param([string]$Endpoint)
    if ([string]::IsNullOrWhiteSpace($Endpoint)) { return }
    $current = [Environment]::GetEnvironmentVariable('YAZYKOVED_ADB_TARGET', 'User')
    if ($current -ne $Endpoint) {
        [Environment]::SetEnvironmentVariable('YAZYKOVED_ADB_TARGET', $Endpoint, 'User')
    }
    $env:YAZYKOVED_ADB_TARGET = $Endpoint
}

function Get-OnlineSerial {
    param([string]$Adb, [string]$PreferredModel)
    $lines = & $Adb devices -l 2>$null
    $fallbackSerial = $null
    foreach ($line in $lines) {
        if ($line -match '^(\S+)\s+device\b(.*)$') {
            $ser = $matches[1]
            $meta = $matches[2]
            if ($PreferredModel -and $meta -match ("model:" + [regex]::Escape($PreferredModel) + "\b")) {
                return $ser
            }
            if (-not $fallbackSerial) {
                $fallbackSerial = $ser
            }
        }
    }
    return $fallbackSerial
}

function Get-MdnsEndpoint {
    param([string]$Adb)
    $lines = & $Adb mdns services 2>$null
    foreach ($line in $lines) {
        if ($line -match '_adb-tls-connect\._tcp\s+(\d+\.\d+\.\d+\.\d+:\d+)') {
            return $matches[1]
        }
    }
    return $null
}

$adb = Resolve-Adb
& $adb start-server | Out-Null

$serial = $null
$endpoint = $null
$deadline = (Get-Date).AddSeconds([Math]::Max(1, $TimeoutSec))

while ((Get-Date) -lt $deadline) {
    $discovered = Get-MdnsEndpoint -Adb $adb
    if ($discovered) {
        $endpoint = $discovered
    }
    $online = Get-OnlineSerial -Adb $adb -PreferredModel $Model
    if ($online) {
        $serial = $online
        if ($endpoint) {
            Sync-UserEnvTarget -Endpoint $endpoint
        } elseif ($serial -match '^\d+\.\d+\.\d+\.\d+:\d+$') {
            Sync-UserEnvTarget -Endpoint $serial
        }
        break
    }
    if ($endpoint) {
        Sync-UserEnvTarget -Endpoint $endpoint
        & $adb connect $endpoint | Out-Null
    }
    [System.Threading.Thread]::Sleep(300)
}

if (-not $serial) {
    $candidates = @()
    if (-not [string]::IsNullOrWhiteSpace($Fallback)) {
        $candidates += $Fallback.Trim()
    }
    $saved = [Environment]::GetEnvironmentVariable('YAZYKOVED_ADB_TARGET', 'User')
    if (-not [string]::IsNullOrWhiteSpace($saved) -and ($candidates -notcontains $saved.Trim())) {
        $candidates += $saved.Trim()
    }
    foreach ($cand in $candidates) {
        & $adb connect $cand | Out-Null
        $online = Get-OnlineSerial -Adb $adb -PreferredModel $Model
        if ($online) {
            $serial = $online
            $endpoint = $cand
            Sync-UserEnvTarget -Endpoint $cand
            break
        }
    }
}

if (-not $serial) {
    Write-Error "No online Android device found via mDNS (timeout ${TimeoutSec}s) or fallback."
    exit 1
}

if ($Quiet) {
    Write-Output $serial
} elseif ($endpoint) {
    Write-Output "CONNECTED: $serial ($endpoint)"
} else {
    Write-Output "CONNECTED: $serial"
}

if ($Install) {
    if ([string]::IsNullOrWhiteSpace($Apk)) {
        $repoRoot = Split-Path -Parent $PSScriptRoot
        $Apk = Join-Path $repoRoot 'mobile\build\app\outputs\flutter-apk\app-release.apk'
    }
    if (-not (Test-Path $Apk)) {
        Write-Error "APK not found: $Apk"
        exit 1
    }
    & $adb -s $serial install -r $Apk
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if ($Launch) {
    & $adb -s $serial shell am start -n "$Package/$Activity"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if (-not [string]::IsNullOrWhiteSpace($Shell)) {
    & $adb -s $serial shell $Shell
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
