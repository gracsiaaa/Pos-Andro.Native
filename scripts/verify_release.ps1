# Run from PowerShell in the extracted project with Flutter and JDK 25 on PATH.
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    . "$PSScriptRoot\dev_env.ps1"
    $scratch = Join-Path $env:GRADLE_USER_HOME 'posandro-temp'
    New-Item -ItemType Directory -Force -Path $scratch | Out-Null
    $env:TEMP = $scratch
    $env:TMP = $scratch
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Gagal mengambil dependensi.' }
    dart format --output=none --set-exit-if-changed lib test
    if ($LASTEXITCODE -ne 0) { throw 'Periksa format kode Dart.' }
    flutter analyze --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'Analisis Flutter gagal.' }
    flutter test --no-pub -j 1 -r expanded
    if ($LASTEXITCODE -ne 0) { throw 'Pengujian gagal.' }
    flutter build apk --release --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'Build APK gagal.' }
    $apkPath = Resolve-Path 'build\app\outputs\flutter-apk\app-release.apk'
    Get-FileHash -Path $apkPath -Algorithm SHA256
} finally {
    Pop-Location
}
