param(
    [Parameter(Mandatory = $true)]
    [string]$ClientSlug,
    [ValidateSet("apk", "appbundle", "web")]
    [string]$Target = "apk"
)

$ErrorActionPreference = "Stop"
$AppDir = Split-Path -Parent $PSScriptRoot
$ConfigPath = Join-Path $PSScriptRoot "clients\$ClientSlug.json"

if (-not (Test-Path $ConfigPath)) {
    throw "White-label config not found: $ConfigPath"
}

$cfg = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$OutDir = Join-Path $PSScriptRoot "build"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

Write-Host "Building white-label app for '$($cfg.APP_NAME)' ($($cfg.APP_ID)) -> $Target" -ForegroundColor Cyan

Push-Location $AppDir
try {
    flutter pub get

    if ($Target -eq "apk") {
        flutter build apk --release `
            --dart-define-from-file="$ConfigPath" `
            -PappId="$($cfg.APP_ID)" `
            -PappName="$($cfg.APP_NAME)"
        if ($LASTEXITCODE -ne 0) { throw "flutter build apk failed ($LASTEXITCODE)" }
        $Src = Join-Path $AppDir "build\app\outputs\flutter-apk\app-release.apk"
        $Dst = Join-Path $OutDir "$ClientSlug-release.apk"
        Copy-Item $Src $Dst -Force
        Write-Host "APK ready: $Dst" -ForegroundColor Green
    }
    elseif ($Target -eq "appbundle") {
        flutter build appbundle --release `
            --dart-define-from-file="$ConfigPath" `
            -PappId="$($cfg.APP_ID)" `
            -PappName="$($cfg.APP_NAME)"
        if ($LASTEXITCODE -ne 0) { throw "flutter build appbundle failed ($LASTEXITCODE)" }
        $Src = Join-Path $AppDir "build\app\outputs\bundle\release\app-release.aab"
        $Dst = Join-Path $OutDir "$ClientSlug-release.aab"
        Copy-Item $Src $Dst -Force
        Write-Host "AAB ready: $Dst" -ForegroundColor Green
    }
    else {
        flutter build web --release --dart-define-from-file="$ConfigPath"
        if ($LASTEXITCODE -ne 0) { throw "flutter build web failed ($LASTEXITCODE)" }
        Write-Host "Web build ready at: $AppDir\build\web" -ForegroundColor Green
    }
}
finally {
    Pop-Location
}
