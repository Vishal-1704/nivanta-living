param(
    [Parameter(Mandatory = $true)]
    [string]$ClientSlug,
    [ValidateSet("apk", "appbundle", "both", "web")]
    [string]$Target = "apk",
    [switch]$InstallToDevice
)

$ErrorActionPreference = "Stop"
$AppDir = Split-Path -Parent $PSScriptRoot
$ClientsDir = Join-Path $PSScriptRoot "clients"
$ClientFolder = Join-Path $ClientsDir $ClientSlug
$FolderConfig = Join-Path $ClientFolder "config.json"
$FlatConfig = Join-Path $ClientsDir "$ClientSlug.json"

if (Test-Path $FolderConfig) {
    $ConfigPath = $FolderConfig
    $ClientOutDir = Join-Path $ClientFolder "output"
    $IconResDir = Join-Path $ClientFolder "android_res"
} elseif (Test-Path $FlatConfig) {
    $ConfigPath = $FlatConfig
    $ClientOutDir = Join-Path $PSScriptRoot "build"
    $IconResDir = $null
} else {
    throw "White-label config not found: $FolderConfig or $FlatConfig"
}

$cfg = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$OutDir = Join-Path $PSScriptRoot "build"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path $ClientOutDir | Out-Null

$AppName = if ($cfg.APP_NAME) { $cfg.APP_NAME } else { "Nivanta PG" }
$AppId = if ($cfg.APP_ID) { $cfg.APP_ID } else { "com.nivanta.$ClientSlug" }
$VersionName = if ($cfg.VERSION_NAME) { "$($cfg.VERSION_NAME)" } else { "1.0.0" }
$VersionCode = if ($cfg.VERSION_CODE) { "$($cfg.VERSION_CODE)" } else { "1" }

$GradleArgs = @(
    "--dart-define-from-file=$ConfigPath",
    "-PappId=$AppId",
    "-PappName=$AppName",
    "-PversionName=$VersionName",
    "-PversionCode=$VersionCode"
)
if ($IconResDir -and (Test-Path $IconResDir)) {
    $GradleArgs += "-PiconResDir=$IconResDir"
}

Write-Host "Building white-label app '$AppName' ($AppId v$VersionName+$VersionCode) -> $Target" -ForegroundColor Cyan

$AppIconAsset = Join-Path $AppDir "assets\brand\app_icon.png"
$BackupIconAsset = Join-Path $env:TEMP ("nivanta_app_icon_backup_" + [guid]::NewGuid().ToString("N") + ".png")
$ClientIconPng = if (Test-Path (Join-Path $ClientFolder "store_icon_512.png")) {
    Join-Path $ClientFolder "store_icon_512.png"
} elseif (Test-Path (Join-Path $ClientFolder "icon_source.png")) {
    Join-Path $ClientFolder "icon_source.png"
} else {
    $null
}
$SwappedIcon = $false
if ($ClientIconPng -and (Test-Path $AppIconAsset)) {
    Copy-Item $AppIconAsset $BackupIconAsset -Force
    Copy-Item $ClientIconPng $AppIconAsset -Force
    $SwappedIcon = $true
}

Push-Location $AppDir
try {
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed ($LASTEXITCODE)" }

    $BuiltApkPath = $null

    if ($Target -eq "apk" -or $Target -eq "both") {
        & flutter build apk --release @GradleArgs
        if ($LASTEXITCODE -ne 0) { throw "flutter build apk failed ($LASTEXITCODE)" }
        $Src = Join-Path $AppDir "build\app\outputs\flutter-apk\app-release.apk"
        $DstShared = Join-Path $OutDir "$ClientSlug-release.apk"
        $DstClient = Join-Path $ClientOutDir "$ClientSlug-release.apk"
        Copy-Item $Src $DstShared -Force
        if ($DstClient -ne $DstShared) { Copy-Item $Src $DstClient -Force }
        $BuiltApkPath = $DstClient
        Write-Host "APK ready: $DstClient" -ForegroundColor Green
    }

    if ($Target -eq "appbundle" -or $Target -eq "both") {
        & flutter build appbundle --release @GradleArgs
        if ($LASTEXITCODE -ne 0) { throw "flutter build appbundle failed ($LASTEXITCODE)" }
        $Src = Join-Path $AppDir "build\app\outputs\bundle\release\app-release.aab"
        $DstShared = Join-Path $OutDir "$ClientSlug-release.aab"
        $DstClient = Join-Path $ClientOutDir "$ClientSlug-release.aab"
        Copy-Item $Src $DstShared -Force
        if ($DstClient -ne $DstShared) { Copy-Item $Src $DstClient -Force }
        Write-Host "AAB ready: $DstClient" -ForegroundColor Green
    }

    if ($Target -eq "web") {
        & flutter build web --release --dart-define-from-file="$ConfigPath"
        if ($LASTEXITCODE -ne 0) { throw "flutter build web failed ($LASTEXITCODE)" }
        Write-Host "Web build ready at: $AppDir\build\web" -ForegroundColor Green
    }

    if ($InstallToDevice -and $BuiltApkPath) {
        $Adb = "C:\Users\Lenovo\AppData\Local\Android\Sdk\platform-tools\adb.exe"
        if (-not (Test-Path $Adb)) { $Adb = "adb" }
        Write-Host "Installing $BuiltApkPath to connected Android device..." -ForegroundColor Cyan
        & $Adb install -r $BuiltApkPath
        if ($LASTEXITCODE -ne 0) { throw "adb install failed ($LASTEXITCODE)" }
        Write-Host "Installed '$AppName' successfully on device!" -ForegroundColor Green
    }
}
finally {
    if ($SwappedIcon -and (Test-Path $BackupIconAsset)) {
        Copy-Item $BackupIconAsset $AppIconAsset -Force
        Remove-Item $BackupIconAsset -Force -ErrorAction SilentlyContinue
    }
    Pop-Location
}
