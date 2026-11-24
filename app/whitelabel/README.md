# Nivanta White-Label APK & Web Build Pipeline

One shared Flutter codebase (`d:\pg\app\`), individualized per PG client at build time **and** dynamically configurable at runtime from Supabase (`organizations`).

## 1. Create a New Client Config
Copy `clients/green_residency.json` to `clients/<client_slug>.json`:
```json
{
  "APP_NAME": "Sharma Living",
  "APP_ID": "com.nivanta.sharmaliving",
  "PRIMARY_HEX": "#0F766E",
  "ACCENT_HEX": "#F59E0B",
  "SUPABASE_URL": "https://YOUR_PROJECT_REF.supabase.co",
  "SUPABASE_ANON_KEY": "YOUR_SUPABASE_ANON_KEY"
}
```

## 2. Build Branded APK / Web in One Command
```powershell
# Android APK (outputs app/whitelabel/build/sharma_living-release.apk)
.\app\whitelabel\build_whitelabel.ps1 -ClientSlug sharma_living -Target apk

# Web build
.\app\whitelabel\build_whitelabel.ps1 -ClientSlug sharma_living -Target web
```

> **Note:** On first Android build, run `flutter doctor --android-licenses` once on your machine to accept Android SDK licenses.
