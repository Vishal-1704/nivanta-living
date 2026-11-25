# Nivanta White-Label App Studio & CLI Pipeline

One shared Flutter codebase (`d:\pg\app\`), individualized per PG client with its own folder, launcher icons (all Android densities + Adaptive v26 + Play Store 512px), package ID, colors, optional `TARGET_ORG_ID`, APK, and AAB.

## 1. Visual Web Studio (Recommended)
Run from `d:\pg\`:
```powershell
.\app\whitelabel\start_studio.ps1
```
Opens `http://127.0.0.1:8765` where you can:
1. Enter **App Name**, **App Code** (creates `app/whitelabel/clients/<app_code>/`), **Package ID**, **Colors**, **Version**, **Supabase URL/Key**, and optional **Target Org ID**.
2. Upload any PNG/JPG logo (or click **Auto-Generate Brand Monogram Icon**) to automatically slice `mipmap-mdpi (48)` .. `xxxhdpi (192)`, `drawable-nodpi/ic_launcher_foreground (432)`, `mipmap-anydpi-v26` XMLs, and `store_icon_512.png`.
3. Click **Build Release APK**, **Build Release AAB**, **Build Both**, or **Build APK & Install on S24** and download `.apk` / `.aab` directly from the webpage.

## 2. CLI Build Pipeline
```powershell
# Build APK + AAB for a client folder (outputs into clients/<app_code>/output/ and whitelabel/build/)
.\app\whitelabel\build_whitelabel.ps1 -ClientSlug nivanta_pilot -Target both

# Build APK and install onto connected ADB phone
.\app\whitelabel\build_whitelabel.ps1 -ClientSlug nivanta_pilot -Target apk -InstallToDevice
```

> **Note:** For Google Play upload, configure a release upload keystore in `android/app/build.gradle.kts` (`key.properties`) instead of the pilot debug signing config.
