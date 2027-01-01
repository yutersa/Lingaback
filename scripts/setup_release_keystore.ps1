param(
    [string]$KeystorePath = "mobile\android\yazykoved-release.jks",
    [string]$PropertiesPath = "mobile\android\key.properties",
    [string]$Alias = "yazykoved",
    [int]$ValidityDays = 10000,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$resolvedKeystore = if ([System.IO.Path]::IsPathRooted($KeystorePath)) { $KeystorePath } else { Join-Path $repoRoot $KeystorePath }
$resolvedProps = if ([System.IO.Path]::IsPathRooted($PropertiesPath)) { $PropertiesPath } else { Join-Path $repoRoot $PropertiesPath }

if ((Test-Path $resolvedKeystore) -and -not $Force) {
    Write-Host "Keystore already exists: $resolvedKeystore"
    Write-Host "Pass -Force to overwrite."
    exit 0
}

$keytool = Get-Command keytool -ErrorAction SilentlyContinue
if (-not $keytool) {
    $javaCandidates = @(
        "$env:JAVA_HOME\bin\keytool.exe",
        "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
    )
    $found = $javaCandidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
    if (-not $found) {
        Write-Error "keytool not found. Install JDK 17+ or set JAVA_HOME."
        exit 1
    }
    $keytoolCmd = $found
} else {
    $keytoolCmd = $keytool.Source
}

$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 24
$rng.GetBytes($bytes)
$password = [Convert]::ToBase64String($bytes).Replace("+", "A").Replace("/", "B").Replace("=", "")

$keystoreDir = Split-Path -Parent $resolvedKeystore
if (-not (Test-Path $keystoreDir)) {
    New-Item -ItemType Directory -Path $keystoreDir -Force | Out-Null
}
if (Test-Path $resolvedKeystore) {
    Remove-Item -Path $resolvedKeystore -Force
}

& $keytoolCmd -genkeypair -v `
    -keystore $resolvedKeystore `
    -storetype PKCS12 `
    -alias $Alias `
    -keyalg RSA `
    -keysize 4096 `
    -validity $ValidityDays `
    -storepass $password `
    -keypass $password `
    -dname "CN=Yazykoved, OU=Mobile, O=Yazykoved, L=Moscow, S=Moscow, C=RU"

if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$relativeStore = [System.IO.Path]::GetFileName($resolvedKeystore)
$propsContent = @(
    "storePassword=$password",
    "keyPassword=$password",
    "keyAlias=$Alias",
    "storeFile=$relativeStore"
) -join "`n"

[System.IO.File]::WriteAllText($resolvedProps, $propsContent, [System.Text.UTF8Encoding]::new($false))

Write-Host ""
Write-Host "Release keystore generated (gitignored): $resolvedKeystore"
Write-Host "Properties written (gitignored): $resolvedProps"
Write-Host "Add the SHA-1 and SHA-256 fingerprints below to Firebase Console -> Project Settings -> Android app -> SHA certificate fingerprints, then re-download google-services.json:"
Write-Host ""
& $keytoolCmd -list -v -keystore $resolvedKeystore -alias $Alias -storepass $password | Select-String -Pattern "SHA1:|SHA256:"
