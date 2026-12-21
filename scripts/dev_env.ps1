$AppRoot = Split-Path -Parent $PSScriptRoot
$GradleCache = 'D:\DevCache\Gradle'
$PubCache = 'D:\DevCache\Pub'

foreach ($Dir in @($GradleCache, $PubCache)) {
    if (-not (Test-Path -LiteralPath $Dir)) {
        New-Item -ItemType Directory -Path $Dir -Force | Out-Null
    }
    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) {
        throw "Cache path is not a directory: $Dir"
    }
}

$env:GRADLE_USER_HOME = $GradleCache
$env:PUB_CACHE = $PubCache

Write-Host "AppRoot          : $AppRoot"
Write-Host "GRADLE_USER_HOME : $env:GRADLE_USER_HOME"
Write-Host "PUB_CACHE        : $env:PUB_CACHE"
