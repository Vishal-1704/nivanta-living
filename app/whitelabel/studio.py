#!/usr/bin/env python3
"""
Nivanta White-Label App Factory & Web Studio
- Creates per-client folders: app/whitelabel/clients/<app_code>/
- Generates all Android mipmap + Adaptive v26 + Play Store 512px icons via Pillow
- Runs build_whitelabel.ps1 to build APK, AAB (or Both), and install to ADB device
"""
from __future__ import annotations

import argparse
import base64
import io
import json
import mimetypes
import os
import re
import shutil
import subprocess
import sys
import threading
import time
import urllib.parse
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont

WHITELABEL_DIR = Path(__file__).resolve().parent
APP_DIR = WHITELABEL_DIR.parent
CLIENTS_DIR = WHITELABEL_DIR / "clients"
BUILD_DIR = WHITELABEL_DIR / "build"
ANDROID_MAIN_RES = APP_DIR / "android" / "app" / "src" / "main" / "res"
BUILD_SCRIPT = WHITELABEL_DIR / "build_whitelabel.ps1"

FLUTTER_BIN = r"C:\Users\Lenovo\develop\flutter\bin"
ADB_EXE = r"C:\Users\Lenovo\AppData\Local\Android\Sdk\platform-tools\adb.exe"

MIPMAP_SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
"""

BUILD_LOCK = threading.Lock()
BUILD_STATE: dict[str, Any] = {
    "running": False,
    "client_slug": "",
    "action": "",
    "started_at": 0.0,
    "exit_code": None,
    "logs": [],
}


def sanitize_slug(raw: str) -> str:
    s = re.sub(r"[^a-z0-9_]+", "_", raw.strip().lower()).strip("_")
    return s or "pg_client"


def normalize_hex(raw: str, fallback: str = "#4F46E5") -> str:
    clean = (raw or "").strip().lstrip("#")
    if re.fullmatch(r"[0-9a-fA-F]{6}", clean):
        return f"#{clean.upper()}"
    return fallback


def hex_to_rgba(hex_str: str, alpha: int = 255) -> tuple[int, int, int, int]:
    h = normalize_hex(hex_str).lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def draw_nivanta_monogram_rgba(size: int, bg_hex: str | None = "#4F46E5", stroke_rgba=(255, 255, 255, 255), scale: float = 0.56) -> Image.Image:
    """Renders the exact rounded-stroke geometric N monogram at 4x supersampling."""
    ss = size * 4
    img = Image.new("RGBA", (ss, ss), hex_to_rgba(bg_hex) if bg_hex else (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Geometry matched to SVG viewBox 0..24: M5 19V5l14 14V5, stroke-width 2.8
    span = ss * scale
    offset = (ss - span) / 2.0
    # Map normalized 5..19 (width 14 out of 24) to span
    def pt(x24: float, y24: float) -> tuple[float, float]:
        nx = (x24 - 5.0) / 14.0
        ny = (y24 - 5.0) / 14.0
        return (offset + nx * span, offset + ny * span)

    p1 = pt(5, 19)
    p2 = pt(5, 5)
    p3 = pt(19, 19)
    p4 = pt(19, 5)
    sw = max(4, int(round(span * (2.8 / 14.0))))
    r = sw / 2.0

    for a, b in [(p1, p2), (p2, p3), (p3, p4)]:
        draw.line([a, b], fill=stroke_rgba, width=sw)
    for px, py in [p1, p2, p3, p4]:
        draw.ellipse([px - r, py - r, px + r, py + r], fill=stroke_rgba)

    return img.resize((size, size), Image.Resampling.LANCZOS)


def draw_client_monogram_rgba(
    size: int,
    letter: str,
    bg_hex: str | None,
    fg_rgba: tuple[int, int, int, int] = (255, 255, 255, 255),
    scale: float = 0.54,
) -> Image.Image:
    """Renders a clean editorial initial monogram at 4x supersampling."""
    ch = (letter.strip()[:1] or "P").upper()
    if ch == "N" and normalize_hex(bg_hex or "#4F46E5") in ("#4F46E5", "#0B1220"):
        return draw_nivanta_monogram_rgba(size, bg_hex=bg_hex, stroke_rgba=fg_rgba, scale=scale)

    ss = size * 4
    img = Image.new("RGBA", (ss, ss), hex_to_rgba(bg_hex) if bg_hex else (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    font_size = int(ss * scale * 1.05)
    font = None
    for candidate in [
        r"C:\Windows\Fonts\segoeuib.ttf",
        r"C:\Windows\Fonts\arialbd.ttf",
        r"C:\Windows\Fonts\calibrib.ttf",
    ]:
        if os.path.exists(candidate):
            font = ImageFont.truetype(candidate, font_size)
            break
    if font is None:
        font = ImageFont.load_default()

    bbox = draw.textbbox((0, 0), ch, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    x = (ss - tw) / 2.0 - bbox[0]
    y = (ss - th) / 2.0 - bbox[1]
    draw.text((x, y), ch, font=font, fill=fg_rgba)
    return img.resize((size, size), Image.Resampling.LANCZOS)


def build_android_icon_set(
    source_img: Image.Image,
    out_res_dir: Path,
    bg_hex: str,
    store_icon_path: Path | None = None,
    source_copy_path: Path | None = None,
) -> dict[str, str]:
    """Generates full 1024 master, 512 store icon, 5 mipmap densities, and Adaptive v26 icons."""
    bg_hex = normalize_hex(bg_hex, "#4F46E5")
    bg_rgba = hex_to_rgba(bg_hex)
    src = source_img.convert("RGBA")

    # 1. Normalize 1024x1024 square icon_source.png (centered onto bg_hex)
    master = Image.new("RGBA", (1024, 1024), bg_rgba)
    fitted_full = src.copy()
    fitted_full.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
    master.paste(fitted_full, ((1024 - fitted_full.width) // 2, (1024 - fitted_full.height) // 2), fitted_full)
    if source_copy_path:
        source_copy_path.parent.mkdir(parents=True, exist_ok=True)
        master.save(source_copy_path, "PNG")

    # 2. Play Store 512x512
    if store_icon_path:
        store_icon_path.parent.mkdir(parents=True, exist_ok=True)
        master.resize((512, 512), Image.Resampling.LANCZOS).save(store_icon_path, "PNG")

    generated: dict[str, str] = {}

    # 3. Legacy / pre-Oreo mipmap densities (full square with subtle rounded feel left to launcher)
    for folder, px in MIPMAP_SIZES.items():
        target = out_res_dir / folder / "ic_launcher.png"
        target.parent.mkdir(parents=True, exist_ok=True)
        master.resize((px, px), Image.Resampling.LANCZOS).save(target, "PNG")
        generated[folder] = f"{px}x{px}"

    # 4. Adaptive Icon Foreground (432x432 with 62% safe-zone content so squircle/circle masks never clip)
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    safe = src.copy()
    safe.thumbnail((276, 276), Image.Resampling.LANCZOS)
    fg.paste(safe, ((432 - safe.width) // 2, (432 - safe.height) // 2), safe)
    fg_path = out_res_dir / "drawable-nodpi" / "ic_launcher_foreground.png"
    fg_path.parent.mkdir(parents=True, exist_ok=True)
    fg.save(fg_path, "PNG")
    generated["adaptive_foreground"] = "432x432"

    # 5. Adaptive Background color & v26 XMLs
    val_dir = out_res_dir / "values"
    val_dir.mkdir(parents=True, exist_ok=True)
    (val_dir / "ic_launcher_background.xml").write_text(
        f'<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">{bg_hex}</color>\n</resources>\n',
        encoding="utf-8",
    )

    anydpi_dir = out_res_dir / "mipmap-anydpi-v26"
    anydpi_dir.mkdir(parents=True, exist_ok=True)
    (anydpi_dir / "ic_launcher.xml").write_text(ADAPTIVE_XML, encoding="utf-8")
    (anydpi_dir / "ic_launcher_round.xml").write_text(ADAPTIVE_XML, encoding="utf-8")
    return generated


def seed_default_nivanta_icons() -> None:
    """Updates default Android main res icons + ensures nivanta_pilot client folder exists."""
    fg_only = draw_nivanta_monogram_rgba(1024, bg_hex=None, stroke_rgba=(255, 255, 255, 255), scale=0.58)
    build_android_icon_set(
        fg_only,
        ANDROID_MAIN_RES,
        bg_hex="#4F46E5",
    )

    # Also ensure clients/nivanta_pilot/ folder exists alongside flat nivanta_pilot.json
    pilot_flat = CLIENTS_DIR / "nivanta_pilot.json"
    pilot_cfg: dict[str, Any] = {
        "APP_NAME": "Nivanta PG",
        "APP_CODE": "nivanta_pilot",
        "APP_ID": "com.nivanta.pilot",
        "PRIMARY_HEX": "#4F46E5",
        "ACCENT_HEX": "#059669",
        "ICON_BG_HEX": "#4F46E5",
        "SUPABASE_URL": "https://flygnqkhyoigfdwzueas.supabase.co",
        "SUPABASE_ANON_KEY": "sb_publishable_xXYTQ9ZS1msU61vPEby4TA_mIXTfXKU",
        "TARGET_ORG_ID": "",
        "VERSION_NAME": "1.0.0",
        "VERSION_CODE": 1,
    }
    if pilot_flat.exists():
        try:
            loaded = json.loads(pilot_flat.read_text(encoding="utf-8"))
            pilot_cfg.update(loaded)
        except Exception:
            pass
    pilot_cfg["APP_CODE"] = "nivanta_pilot"
    pilot_cfg.setdefault("ICON_BG_HEX", "#4F46E5")
    pilot_cfg.setdefault("VERSION_NAME", "1.0.0")
    pilot_cfg.setdefault("VERSION_CODE", 1)
    pilot_cfg.setdefault("TARGET_ORG_ID", "")

    pilot_dir = CLIENTS_DIR / "nivanta_pilot"
    pilot_dir.mkdir(parents=True, exist_ok=True)
    (pilot_dir / "config.json").write_text(json.dumps(pilot_cfg, indent=2) + "\n", encoding="utf-8")
    build_android_icon_set(
        fg_only,
        pilot_dir / "android_res",
        bg_hex=str(pilot_cfg.get("ICON_BG_HEX", "#4F46E5")),
        store_icon_path=pilot_dir / "store_icon_512.png",
        source_copy_path=pilot_dir / "icon_source.png",
    )


def list_clients() -> list[dict[str, Any]]:
    CLIENTS_DIR.mkdir(parents=True, exist_ok=True)
    items: dict[str, dict[str, Any]] = {}

    for sub in sorted(CLIENTS_DIR.iterdir()):
        if sub.is_dir() and (sub / "config.json").exists():
            slug = sub.name
            try:
                cfg = json.loads((sub / "config.json").read_text(encoding="utf-8"))
            except Exception:
                cfg = {}
            out_dir = sub / "output"
            apk_file = out_dir / f"{slug}-release.apk"
            aab_file = out_dir / f"{slug}-release.aab"
            items[slug] = {
                "slug": slug,
                "folder": str(sub),
                "has_folder": True,
                "has_icons": (sub / "android_res" / "mipmap-xxxhdpi" / "ic_launcher.png").exists(),
                "apk_size_mb": round(apk_file.stat().st_size / (1024 * 1024), 2) if apk_file.exists() else None,
                "aab_size_mb": round(aab_file.stat().st_size / (1024 * 1024), 2) if aab_file.exists() else None,
                "config": cfg,
            }

    for flat in sorted(CLIENTS_DIR.glob("*.json")):
        slug = flat.stem
        if slug in items:
            continue
        try:
            cfg = json.loads(flat.read_text(encoding="utf-8"))
        except Exception:
            cfg = {}
        apk_file = BUILD_DIR / f"{slug}-release.apk"
        aab_file = BUILD_DIR / f"{slug}-release.aab"
        items[slug] = {
            "slug": slug,
            "folder": str(flat),
            "has_folder": False,
            "has_icons": False,
            "apk_size_mb": round(apk_file.stat().st_size / (1024 * 1024), 2) if apk_file.exists() else None,
            "aab_size_mb": round(aab_file.stat().st_size / (1024 * 1024), 2) if aab_file.exists() else None,
            "config": cfg,
        }

    return list(items.values())


def sql_lit(val: str) -> str:
    return "'" + (val or "").replace("'", "''") + "'"


def generate_provision_sql(cfg: dict[str, Any], owner: dict[str, Any]) -> str:
    """Generates a zero-secret idempotent Supabase SQL Editor script for Owner + Org + optional 1st PG."""
    import uuid

    org_id = (cfg.get("TARGET_ORG_ID") or "").strip() or str(uuid.uuid4())
    org_name = (cfg.get("APP_NAME") or "My PG").strip()
    org_slug = f"{sanitize_slug(cfg.get('APP_CODE') or org_name).replace('_', '-')}-{org_id[:6]}"
    primary_hex = normalize_hex(cfg.get("PRIMARY_HEX", "#4F46E5"))
    accent_hex = normalize_hex(cfg.get("ACCENT_HEX", "#059669"))

    owner_name = (owner.get("OWNER_NAME") or "PG Owner").strip()
    owner_phone = re.sub(r"\D", "", owner.get("OWNER_PHONE") or "")[-10:]
    owner_pin = (owner.get("OWNER_PIN") or "123456").strip()
    owner_email = (owner.get("OWNER_EMAIL") or "").strip()
    owner_upi = (owner.get("OWNER_UPI") or "").strip()
    notice_days = int(owner.get("NOTICE_DAYS") or 30)

    pg_name = (owner.get("PG_NAME") or "").strip()
    pg_city = (owner.get("PG_CITY") or "Gurugram").strip()
    pg_rate = float(owner.get("PG_RATE") or 10)
    pg_grace = int(owner.get("PG_GRACE") or 7)

    auth_email = owner_email if "@" in owner_email else f"{owner_phone or '9999999999'}@auth.nivanta.local"

    prop_sql = ""
    if pg_name:
        prop_sql = f"""
  INSERT INTO public.properties (org_id, name, city, electricity_rate, default_grace_days)
  SELECT v_org_id, {sql_lit(pg_name)}, {sql_lit(pg_city)}, {pg_rate:.2f}, {pg_grace}
  WHERE NOT EXISTS (
    SELECT 1 FROM public.properties WHERE org_id = v_org_id AND lower(name) = lower({sql_lit(pg_name)})
  );"""

    return f"""-- ============================================================================
-- Nivanta White-Label Client Provisioning Script ({org_name})
-- Paste into Supabase Dashboard -> SQL Editor and click RUN.
-- ============================================================================
CREATE EXTENSION IF NOT EXISTS pgcrypto;

DO $$
DECLARE
  v_org_id      uuid := {sql_lit(org_id)}::uuid;
  v_user_id     uuid;
  v_phone       text := right(regexp_replace({sql_lit(owner_phone)}, '\\D', '', 'g'), 10);
  v_auth_email  text := {sql_lit(auth_email)};
  v_pass        text := {sql_lit(owner_pin)};
BEGIN
  IF length(v_phone) <> 10 THEN
    RAISE EXCEPTION 'Enter a valid 10-digit owner phone before running SQL.';
  END IF;
  IF length(v_pass) < 6 THEN
    RAISE EXCEPTION 'Owner PIN/password must be at least 6 characters.';
  END IF;

  -- 1. Find existing user by phone or email, or create confirmed Supabase Auth user
  SELECT user_id INTO v_user_id FROM public.profiles WHERE phone = v_phone LIMIT 1;
  IF v_user_id IS NULL THEN
    SELECT id INTO v_user_id FROM auth.users WHERE lower(email) = lower(v_auth_email) LIMIT 1;
  END IF;

  IF v_user_id IS NULL THEN
    v_user_id := gen_random_uuid();
    INSERT INTO auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change,
      phone_change, phone_change_token, email_change_token_current, reauthentication_token
    ) VALUES (
      '00000000-0000-0000-0000-000000000000',
      v_user_id,
      'authenticated',
      'authenticated',
      v_auth_email,
      extensions.crypt(v_pass, extensions.gen_salt('bf')),
      now(),
      '{{"provider":"email","providers":["email"]}}'::jsonb,
      jsonb_build_object('full_name', {sql_lit(owner_name)}, 'phone', v_phone, 'recovery_email', {sql_lit(owner_email)}),
      now(),
      now(),
      '', '', '', '', '', '', '', ''
    );

    INSERT INTO auth.identities (
      id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
    ) VALUES (
      gen_random_uuid(),
      v_user_id,
      jsonb_build_object('sub', v_user_id::text, 'email', v_auth_email),
      'email',
      v_user_id::text,
      now(), now(), now()
    );
  END IF;

  INSERT INTO public.profiles (user_id, full_name, phone, recovery_email)
  VALUES (v_user_id, {sql_lit(owner_name)}, v_phone, {sql_lit(owner_email)})
  ON CONFLICT (user_id) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    phone = EXCLUDED.phone,
    recovery_email = CASE WHEN EXCLUDED.recovery_email <> '' THEN EXCLUDED.recovery_email ELSE public.profiles.recovery_email END;

  -- 2. Create / Update white-label organization locked to TARGET_ORG_ID
  INSERT INTO public.organizations (id, slug, name, primary_color, accent_color, owner_upi_id, default_notice_days, created_by)
  VALUES (v_org_id, {sql_lit(org_slug)}, {sql_lit(org_name)}, {sql_lit(primary_hex)}, {sql_lit(accent_hex)}, {sql_lit(owner_upi)}, {notice_days}, v_user_id)
  ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    primary_color = EXCLUDED.primary_color,
    accent_color = EXCLUDED.accent_color,
    owner_upi_id = CASE WHEN EXCLUDED.owner_upi_id <> '' THEN EXCLUDED.owner_upi_id ELSE public.organizations.owner_upi_id END,
    default_notice_days = EXCLUDED.default_notice_days;

  INSERT INTO public.org_memberships (org_id, user_id, role, is_active)
  VALUES (v_org_id, v_user_id, 'owner', true)
  ON CONFLICT (org_id, user_id, role) DO UPDATE SET is_active = true;
{prop_sql}
END $$;

-- Ensure storage bucket exists for photos, receipts & QR
INSERT INTO storage.buckets (id, name, public)
VALUES ('pg-evidence', 'pg-evidence', true)
ON CONFLICT (id) DO NOTHING;
"""


def save_client_and_icons(payload: dict[str, Any]) -> dict[str, Any]:
    import uuid

    app_name = (payload.get("APP_NAME") or "My PG").strip()
    slug = sanitize_slug(payload.get("APP_CODE") or app_name)
    app_id = (payload.get("APP_ID") or f"com.nivanta.{slug.replace('_', '')}").strip()
    primary_hex = normalize_hex(payload.get("PRIMARY_HEX", "#4F46E5"))
    accent_hex = normalize_hex(payload.get("ACCENT_HEX", "#059669"))
    icon_bg_hex = normalize_hex(payload.get("ICON_BG_HEX") or primary_hex)
    target_org_id = (payload.get("TARGET_ORG_ID") or "").strip()
    if not target_org_id and payload.get("AUTO_ORG_UUID"):
        target_org_id = str(uuid.uuid4())

    cfg = {
        "APP_NAME": app_name,
        "APP_CODE": slug,
        "APP_ID": app_id,
        "PRIMARY_HEX": primary_hex,
        "ACCENT_HEX": accent_hex,
        "ICON_BG_HEX": icon_bg_hex,
        "SUPABASE_URL": (payload.get("SUPABASE_URL") or "").strip(),
        "SUPABASE_ANON_KEY": (payload.get("SUPABASE_ANON_KEY") or "").strip(),
        "TARGET_ORG_ID": target_org_id,
        "VERSION_NAME": (payload.get("VERSION_NAME") or "1.0.0").strip(),
        "VERSION_CODE": int(payload.get("VERSION_CODE") or 1),
    }

    client_dir = CLIENTS_DIR / slug
    client_dir.mkdir(parents=True, exist_ok=True)
    (client_dir / "output").mkdir(parents=True, exist_ok=True)
    (client_dir / "config.json").write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")

    # Keep flat JSON synced if it exists for legacy CLI invocation
    flat_json = CLIENTS_DIR / f"{slug}.json"
    if flat_json.exists():
        flat_json.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")

    owner_meta = payload.get("OWNER_PROVISION") or {}
    provision_sql = generate_provision_sql(cfg, owner_meta)
    (client_dir / "provision_owner.sql").write_text(provision_sql, encoding="utf-8")

    icon_b64 = payload.get("ICON_BASE64") or ""
    regen_monogram = bool(payload.get("AUTO_MONOGRAM"))
    src_path = client_dir / "icon_source.png"

    if icon_b64:
        raw = icon_b64.split(",", 1)[-1]
        img = Image.open(io.BytesIO(base64.b64decode(raw)))
    elif regen_monogram or not src_path.exists():
        img = draw_client_monogram_rgba(1024, app_name[:1], bg_hex=None, scale=0.56)
    else:
        img = Image.open(src_path)

    sizes = build_android_icon_set(
        img,
        client_dir / "android_res",
        bg_hex=icon_bg_hex,
        store_icon_path=client_dir / "store_icon_512.png",
        source_copy_path=src_path,
    )
    return {
        "slug": slug,
        "folder": str(client_dir),
        "config": cfg,
        "sizes": sizes,
        "provision_sql": provision_sql,
    }


def get_adb_devices() -> list[str]:
    adb = ADB_EXE if os.path.exists(ADB_EXE) else "adb"
    try:
        res = subprocess.run([adb, "devices"], capture_output=True, text=True, timeout=5)
        lines = [l.strip() for l in res.stdout.splitlines()[1:] if l.strip() and "\tdevice" in l]
        return [l.split("\t")[0] for l in lines]
    except Exception:
        return []


def run_build_async(slug: str, target: str, install: bool) -> bool:
    with BUILD_LOCK:
        if BUILD_STATE["running"]:
            return False
        BUILD_STATE["running"] = True
        BUILD_STATE["client_slug"] = slug
        BUILD_STATE["action"] = f"{target}{' + adb install' if install else ''}"
        BUILD_STATE["started_at"] = time.time()
        BUILD_STATE["exit_code"] = None
        BUILD_STATE["logs"] = [f"[{time.strftime('%H:%M:%S')}] Starting build for '{slug}' -> {target}...\n"]

    def worker() -> None:
        env = os.environ.copy()
        if os.path.isdir(FLUTTER_BIN):
            env["PATH"] = FLUTTER_BIN + os.pathsep + env.get("PATH", "")
        cmd = [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(BUILD_SCRIPT),
            "-ClientSlug",
            slug,
            "-Target",
            target,
        ]
        if install:
            cmd.append("-InstallToDevice")

        code = 1
        try:
            proc = subprocess.Popen(
                cmd,
                cwd=str(APP_DIR),
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                bufsize=1,
            )
            assert proc.stdout is not None
            for line in proc.stdout:
                with BUILD_LOCK:
                    BUILD_STATE["logs"].append(line)
                    if len(BUILD_STATE["logs"]) > 400:
                        BUILD_STATE["logs"] = BUILD_STATE["logs"][-400:]
            code = proc.wait()
        except Exception as exc:
            with BUILD_LOCK:
                BUILD_STATE["logs"].append(f"\nERROR: {exc}\n")
        finally:
            with BUILD_LOCK:
                BUILD_STATE["running"] = False
                BUILD_STATE["exit_code"] = code
                BUILD_STATE["logs"].append(f"\n[{time.strftime('%H:%M:%S')}] Finished with exit code {code}\n")

    threading.Thread(target=worker, daemon=True).start()
    return True


HTML_PAGE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1"/>
<title>Nivanta White-Label App Studio</title>
<style>
  :root { --bg:#F8FAFC; --card:#FFFFFF; --ink:#0B1220; --muted:#64748B; --line:#E2E8F0; --brand:#4F46E5; --ok:#059669; --err:#DC2626; }
  * { box-sizing: border-box; font-family: Inter, "Segoe UI", system-ui, sans-serif; }
  body { margin: 0; background: var(--bg); color: var(--ink); }
  header { background: var(--card); border-bottom: 1px solid var(--line); padding: 14px 24px; display: flex; align-items: center; justify-content: space-between; gap: 16px; position: sticky; top: 0; z-index: 10; }
  .brand { display: flex; align-items: center; gap: 12px; }
  .logo-box { width: 36px; height: 36px; border-radius: 10px; background: var(--brand); color: #fff; display: grid; place-items: center; font-weight: 800; }
  .pill { font-size: 12px; padding: 5px 10px; border-radius: 999px; border: 1px solid var(--line); background: #fff; font-weight: 600; }
  .pill.ok { color: var(--ok); border-color: #A7F3D0; background: #ECFDF5; }
  .layout { max-width: 1240px; margin: 20px auto; padding: 0 20px 40px; display: grid; grid-template-columns: 280px 1fr; gap: 20px; align-items: start; }
  @media (max-width: 920px) { .layout { grid-template-columns: 1fr; } }
  .card { background: var(--card); border: 1px solid var(--line); border-radius: 16px; padding: 18px; }
  h2 { margin: 0 0 12px; font-size: 16px; font-weight: 700; }
  .client-item { padding: 10px 12px; border: 1px solid var(--line); border-radius: 12px; margin-bottom: 8px; cursor: pointer; display: flex; align-items: center; gap: 10px; transition: .15s; }
  .client-item:hover, .client-item.active { border-color: var(--brand); background: #EEF2FF; }
  .client-thumb { width: 34px; height: 34px; border-radius: 8px; object-fit: cover; background: var(--ink); }
  .grid2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  .grid3 { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 12px; }
  @media (max-width: 640px) { .grid2, .grid3 { grid-template-columns: 1fr; } }
  label { display: block; font-size: 12px; font-weight: 600; color: var(--muted); margin-bottom: 4px; }
  input[type=text], input[type=number] { width: 100%; padding: 9px 11px; border: 1px solid var(--line); border-radius: 10px; font-size: 13.5px; color: var(--ink); background: #fff; }
  input[type=color] { width: 42px; height: 38px; border: 1px solid var(--line); border-radius: 8px; padding: 2px; background: #fff; cursor: pointer; }
  .color-row { display: flex; gap: 8px; align-items: center; }
  .btn { border: 1px solid var(--line); background: #fff; color: var(--ink); padding: 9px 14px; border-radius: 10px; font-size: 13px; font-weight: 600; cursor: pointer; display: inline-flex; align-items: center; gap: 6px; text-decoration: none; }
  .btn:hover { border-color: #94A3B8; }
  .btn.primary { background: var(--brand); color: #fff; border-color: var(--brand); }
  .btn.dark { background: var(--ink); color: #fff; border-color: var(--ink); }
  .btn.ok { background: var(--ok); color: #fff; border-color: var(--ok); }
  .btn:disabled { opacity: .5; cursor: not-allowed; }
  .previews { display: flex; gap: 16px; flex-wrap: wrap; align-items: center; margin-top: 12px; }
  .prev-box { text-align: center; font-size: 11px; color: var(--muted); }
  .prev-frame { width: 68px; height: 68px; display: grid; place-items: center; overflow: hidden; margin: 0 auto 4px; border: 1px solid var(--line); }
  .prev-squircle { border-radius: 22px; }
  .prev-circle { border-radius: 50%; }
  .prev-square { border-radius: 14px; }
  .prev-frame img { width: 70%; height: 70%; object-fit: contain; }
  .actions { display: flex; flex-wrap: wrap; gap: 10px; margin-top: 14px; }
  pre { background: #0B1220; color: #E2E8F0; border-radius: 12px; padding: 14px; font-size: 12px; line-height: 1.45; max-height: 300px; overflow: auto; margin: 12px 0 0; white-space: pre-wrap; }
  .muted { font-size: 12px; color: var(--muted); }
</style>
</head>
<body>
<header>
  <div class="brand">
    <div class="logo-box">N</div>
    <div>
      <div style="font-weight:700;font-size:15px;">Nivanta White-Label App Studio</div>
      <div class="muted">Create PG Client Folders &middot; Generate All Android Icon Sizes &middot; Build APK &amp; AAB</div>
    </div>
  </div>
  <div id="adbStatus" class="pill">Checking ADB phone...</div>
</header>

<div class="layout">
  <aside class="card">
    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px;">
      <h2 style="margin:0;">Client Apps</h2>
      <button class="btn primary" style="padding:6px 10px;font-size:12px;" onclick="newClient()">+ New</button>
    </div>
    <div id="clientList">Loading...</div>
  </aside>

  <main style="display:flex;flex-direction:column;gap:16px;">
    <section class="card">
      <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:8px;margin-bottom:12px;">
        <h2 style="margin:0;">1. App Identity &amp; Multi-Tenant Config</h2>
        <span id="folderBadge" class="pill">Folder: app/whitelabel/clients/nivanta_pilot/</span>
      </div>
      <div class="grid3">
        <div>
          <label>App Name</label>
          <input id="appName" type="text" placeholder="Sharma Living" oninput="onNameInput()"/>
        </div>
        <div>
          <label>App Code (Folder Name)</label>
          <input id="appCode" type="text" placeholder="sharma_living" oninput="updateFolderBadge()"/>
        </div>
        <div>
          <label>Android Package ID (APP_ID)</label>
          <input id="appId" type="text" placeholder="com.nivanta.sharmaliving"/>
        </div>
      </div>

      <div class="grid3" style="margin-top:12px;">
        <div>
          <label>Primary Brand Color</label>
          <div class="color-row">
            <input id="primaryPick" type="color" value="#4F46E5" oninput="syncHex('primary', this.value)"/>
            <input id="primaryHex" type="text" value="#4F46E5" oninput="syncPick('primary', this.value)"/>
          </div>
        </div>
        <div>
          <label>Accent Color</label>
          <div class="color-row">
            <input id="accentPick" type="color" value="#059669" oninput="syncHex('accent', this.value)"/>
            <input id="accentHex" type="text" value="#059669" oninput="syncPick('accent', this.value)"/>
          </div>
        </div>
        <div>
          <label>Adaptive Icon Background</label>
          <div class="color-row">
            <input id="iconBgPick" type="color" value="#4F46E5" oninput="syncHex('iconBg', this.value); updatePreviewBg()"/>
            <input id="iconBgHex" type="text" value="#4F46E5" oninput="syncPick('iconBg', this.value); updatePreviewBg()"/>
          </div>
        </div>
      </div>

      <div class="grid2" style="margin-top:12px;">
        <div>
          <label>Version Name</label>
          <input id="versionName" type="text" value="1.0.0"/>
        </div>
        <div>
          <label>Version Code</label>
          <input id="versionCode" type="number" value="1"/>
        </div>
      </div>

      <div class="grid2" style="margin-top:12px;">
        <div>
          <label>Supabase URL</label>
          <input id="sbUrl" type="text" value="https://flygnqkhyoigfdwzueas.supabase.co"/>
        </div>
        <div>
          <label>Supabase Anon Key</label>
          <input id="sbKey" type="text" value="sb_publishable_xXYTQ9ZS1msU61vPEby4TA_mIXTfXKU"/>
        </div>
      </div>

      <div style="margin-top:12px;">
        <label>Target Org UUID (Optional &mdash; locks this APK to 1 specific PG owner inside shared DB)</label>
        <input id="targetOrgId" type="text" placeholder="Auto-generated if blank when generating SQL, or paste organizations.id UUID"/>
      </div>
    </section>

    <section class="card">
      <h2>2. Owner &amp; First PG Setup (Generates Supabase SQL Query)</h2>
      <div class="grid3">
        <div><label>Owner Full Name</label><input id="ownerName" type="text" placeholder="Ramesh Sharma"/></div>
        <div><label>Owner 10-Digit Phone</label><input id="ownerPhone" type="text" placeholder="9811001122"/></div>
        <div><label>Initial PIN / Password (min 6)</label><input id="ownerPin" type="text" value="123456"/></div>
      </div>
      <div class="grid3" style="margin-top:10px;">
        <div><label>Recovery Email (Optional)</label><input id="ownerEmail" type="text" placeholder="owner@pgbrand.com"/></div>
        <div><label>Owner UPI ID (Optional)</label><input id="ownerUpi" type="text" placeholder="rameshpg@okicici"/></div>
        <div><label>Default Notice Days</label><input id="noticeDays" type="number" value="30"/></div>
      </div>
      <div class="grid3" style="margin-top:10px;">
        <div><label>1st PG Name (Optional)</label><input id="pgName" type="text" placeholder="Sector 14 Branch"/></div>
        <div><label>1st PG City</label><input id="pgCity" type="text" value="Gurugram"/></div>
        <div><label>Electricity &#8377;/Unit</label><input id="pgRate" type="number" value="10"/></div>
      </div>
    </section>

    <section class="card">
      <h2>3. App Icon Studio (All Android Densities + Adaptive v26 + Store 512px)</h2>
      <div class="actions" style="margin-top:6px;">
        <label class="btn" style="margin:0;color:var(--ink);">
          Upload Logo PNG / JPG
          <input id="iconFile" type="file" accept="image/*" style="display:none;" onchange="handleIconUpload(event)"/>
        </label>
        <button class="btn" onclick="saveClient(true)">Auto-Generate Brand Monogram Icon</button>
        <button class="btn primary" onclick="saveClient(false)">Save Folder &amp; Slice All Icon Sizes</button>
      </div>
      <div class="previews">
        <div class="prev-box"><div class="prev-frame prev-squircle" id="pSq"><img id="imgSq" alt=""/></div>One UI Squircle</div>
        <div class="prev-box"><div class="prev-frame prev-circle" id="pCi"><img id="imgCi" alt=""/></div>Adaptive Circle</div>
        <div class="prev-box"><div class="prev-frame prev-square" id="pRd"><img id="imgRd" alt=""/></div>Store 512px</div>
        <div class="muted" id="iconInfo" style="max-width:440px;">
          Generates <code>mipmap-mdpi (48)</code>, <code>hdpi (72)</code>, <code>xhdpi (96)</code>, <code>xxhdpi (144)</code>, <code>xxxhdpi (192)</code>, <code>drawable-nodpi/ic_launcher_foreground (432)</code>, <code>mipmap-anydpi-v26</code> XMLs, and <code>store_icon_512.png</code>.
        </div>
      </div>
    </section>

    <section class="card">
      <h2>4. Build APK / AAB &amp; Deploy Automation</h2>
      <div class="muted">Builds use Gradle <code>-PiconResDir</code> &amp; <code>--dart-define-from-file</code> cleanly without dirtying Git source files. Note: release signing currently uses debug keystore unless a Play upload keystore is added.</div>
      <div class="actions">
        <button class="btn dark" id="btnApk" onclick="triggerBuild('apk', false)">Build Release APK</button>
        <button class="btn dark" id="btnAab" onclick="triggerBuild('appbundle', false)">Build Release AAB (Play Store)</button>
        <button class="btn primary" id="btnBoth" onclick="triggerBuild('both', false)">Build Both (APK + AAB)</button>
        <button class="btn ok" id="btnInstall" onclick="triggerBuild('apk', true)">Build APK &amp; Install on S24</button>
      </div>
      <div id="artifactLinks" class="actions" style="margin-top:10px;"></div>
      <pre id="buildLogs">Ready. Select or create a white-label PG app above, then click Save or Build.</pre>
    </section>

    <section class="card">
      <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;">
        <h2 style="margin:0;">5. Final Supabase SQL Query (Zero-Secret Provisioning)</h2>
        <button class="btn primary" onclick="copyProvisionSql()">Copy SQL Query</button>
      </div>
      <div class="muted" style="margin-top:4px;">Run this once inside <b>Supabase Dashboard &rarr; SQL Editor</b> to create/link the PG Owner, Organization, and optional first PG matching <code>TARGET_ORG_ID</code>.</div>
      <pre id="sqlPreview" style="max-height:260px;">Fill details above and click "Save Folder &amp; Slice All Icon Sizes" to generate SQL.</pre>
    </section>
  </main>
</div>

<script>
let clients = [];
let currentSlug = 'nivanta_pilot';
let uploadedBase64 = '';
let isNewMode = false;

async function fetchJson(url, opts) {
  const r = await fetch(url, opts);
  const d = await r.json();
  if (!r.ok) throw new Error(d.error || 'Request failed');
  return d;
}

async function loadClients(selectSlug) {
  const data = await fetchJson('/api/clients');
  clients = data.clients || [];
  renderClientList();
  const adb = data.adb_devices || [];
  const adbEl = document.getElementById('adbStatus');
  if (adb.length) {
    adbEl.textContent = 'Phone Connected: ' + adb.join(', ');
    adbEl.className = 'pill ok';
  } else {
    adbEl.textContent = 'No ADB Phone Detected';
    adbEl.className = 'pill';
  }
  const target = selectSlug || currentSlug;
  const found = clients.find(c => c.slug === target) || clients[0];
  if (found && !isNewMode) selectClient(found.slug);
}

function renderClientList() {
  const el = document.getElementById('clientList');
  el.innerHTML = clients.map(c => {
    const active = !isNewMode && c.slug === currentSlug ? 'active' : '';
    const iconUrl = c.has_icons ? `/api/file/${c.slug}/store_icon_512.png?t=${Date.now()}` : '';
    const meta = [
      c.config.APP_ID || '',
      c.apk_size_mb ? `APK ${c.apk_size_mb}MB` : '',
      c.aab_size_mb ? `AAB ${c.aab_size_mb}MB` : ''
    ].filter(Boolean).join(' · ');
    return `<div class="client-item ${active}" onclick="selectClient('${c.slug}')">
      ${iconUrl ? `<img class="client-thumb" src="${iconUrl}" alt=""/>` : `<div class="client-thumb" style="display:grid;place-items:center;color:#fff;font-weight:700;">${(c.config.APP_NAME||'P')[0]}</div>`}
      <div style="min-width:0;flex:1;">
        <div style="font-weight:600;font-size:13.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${c.config.APP_NAME || c.slug}</div>
        <div class="muted" style="font-size:11px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${meta}</div>
      </div>
    </div>`;
  }).join('');
}

function selectClient(slug) {
  isNewMode = false;
  uploadedBase64 = '';
  currentSlug = slug;
  const c = clients.find(x => x.slug === slug);
  if (!c) return;
  const cfg = c.config || {};
  document.getElementById('appName').value = cfg.APP_NAME || '';
  document.getElementById('appCode').value = cfg.APP_CODE || slug;
  document.getElementById('appId').value = cfg.APP_ID || `com.nivanta.${slug.replace(/_/g,'')}`;
  setColor('primary', cfg.PRIMARY_HEX || '#4F46E5');
  setColor('accent', cfg.ACCENT_HEX || '#059669');
  setColor('iconBg', cfg.ICON_BG_HEX || cfg.PRIMARY_HEX || '#4F46E5');
  document.getElementById('versionName').value = cfg.VERSION_NAME || '1.0.0';
  document.getElementById('versionCode').value = cfg.VERSION_CODE || 1;
  document.getElementById('sbUrl').value = cfg.SUPABASE_URL || 'https://flygnqkhyoigfdwzueas.supabase.co';
  document.getElementById('sbKey').value = cfg.SUPABASE_ANON_KEY || 'sb_publishable_xXYTQ9ZS1msU61vPEby4TA_mIXTfXKU';
  document.getElementById('targetOrgId').value = cfg.TARGET_ORG_ID || '';
  updateFolderBadge();
  updatePreviewImages(c.has_icons ? `/api/file/${slug}/android_res/drawable-nodpi/ic_launcher_foreground.png?t=${Date.now()}` : '');
  updatePreviewBg();
  renderArtifacts(c);
  renderClientList();
}

function newClient() {
  isNewMode = true;
  uploadedBase64 = '';
  document.getElementById('appName').value = '';
  document.getElementById('appCode').value = '';
  document.getElementById('appId').value = 'com.nivanta.';
  setColor('primary', '#0F766E');
  setColor('accent', '#F59E0B');
  setColor('iconBg', '#0F766E');
  document.getElementById('versionName').value = '1.0.0';
  document.getElementById('versionCode').value = 1;
  document.getElementById('targetOrgId').value = '';
  updateFolderBadge();
  updatePreviewImages('');
  updatePreviewBg();
  document.getElementById('artifactLinks').innerHTML = '';
  renderClientList();
}

function onNameInput() {
  if (!isNewMode) return;
  const raw = document.getElementById('appName').value;
  const slug = raw.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '');
  document.getElementById('appCode').value = slug;
  document.getElementById('appId').value = 'com.nivanta.' + slug.replace(/_/g, '');
  updateFolderBadge();
}

function updateFolderBadge() {
  const code = document.getElementById('appCode').value.trim() || 'new_pg';
  document.getElementById('folderBadge').textContent = `Folder: app/whitelabel/clients/${code}/`;
}

function setColor(kind, val) {
  document.getElementById(kind + 'Pick').value = val;
  document.getElementById(kind + 'Hex').value = val;
}
function syncHex(kind, val) { document.getElementById(kind + 'Hex').value = val.toUpperCase(); }
function syncPick(kind, val) { if (/^#[0-9a-fA-F]{6}$/.test(val)) document.getElementById(kind + 'Pick').value = val; }

function updatePreviewBg() {
  const bg = document.getElementById('iconBgHex').value || '#4F46E5';
  ['pSq', 'pCi', 'pRd'].forEach(id => document.getElementById(id).style.background = bg);
}
function updatePreviewImages(src) {
  ['imgSq', 'imgCi', 'imgRd'].forEach(id => {
    const img = document.getElementById(id);
    img.src = src;
    img.style.display = src ? 'block' : 'none';
  });
}

function handleIconUpload(ev) {
  const file = ev.target.files[0];
  if (!file) return;
  const reader = new FileReader();
  reader.onload = () => {
    uploadedBase64 = reader.result;
    updatePreviewImages(uploadedBase64);
  };
  reader.readAsDataURL(file);
}

async function saveClient(autoMonogram) {
  const payload = {
    APP_NAME: document.getElementById('appName').value,
    APP_CODE: document.getElementById('appCode').value,
    APP_ID: document.getElementById('appId').value,
    PRIMARY_HEX: document.getElementById('primaryHex').value,
    ACCENT_HEX: document.getElementById('accentHex').value,
    ICON_BG_HEX: document.getElementById('iconBgHex').value,
    VERSION_NAME: document.getElementById('versionName').value,
    VERSION_CODE: parseInt(document.getElementById('versionCode').value || '1', 10),
    SUPABASE_URL: document.getElementById('sbUrl').value,
    SUPABASE_ANON_KEY: document.getElementById('sbKey').value,
    TARGET_ORG_ID: document.getElementById('targetOrgId').value,
    AUTO_ORG_UUID: isNewMode || Boolean(document.getElementById('ownerPhone').value.trim()),
    OWNER_PROVISION: {
      OWNER_NAME: document.getElementById('ownerName').value,
      OWNER_PHONE: document.getElementById('ownerPhone').value,
      OWNER_PIN: document.getElementById('ownerPin').value,
      OWNER_EMAIL: document.getElementById('ownerEmail').value,
      OWNER_UPI: document.getElementById('ownerUpi').value,
      NOTICE_DAYS: parseInt(document.getElementById('noticeDays').value || '30', 10),
      PG_NAME: document.getElementById('pgName').value,
      PG_CITY: document.getElementById('pgCity').value,
      PG_RATE: parseFloat(document.getElementById('pgRate').value || '10'),
    },
    ICON_BASE64: autoMonogram ? '' : uploadedBase64,
    AUTO_MONOGRAM: autoMonogram,
  };
  const res = await fetchJson('/api/save-client', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
  });
  isNewMode = false;
  uploadedBase64 = '';
  currentSlug = res.slug;
  if (res.config && res.config.TARGET_ORG_ID) {
    document.getElementById('targetOrgId').value = res.config.TARGET_ORG_ID;
  }
  if (res.provision_sql) {
    document.getElementById('sqlPreview').textContent = res.provision_sql;
  }
  document.getElementById('buildLogs').textContent =
    `Saved client folder: ${res.folder}\nGenerated icons: ${JSON.stringify(res.sizes)}`;
  await loadClients(res.slug);
}

function copyProvisionSql() {
  const txt = document.getElementById('sqlPreview').textContent || '';
  navigator.clipboard.writeText(txt).then(() => alert('SQL copied! Paste into Supabase SQL Editor -> Run.'));
}

function renderArtifacts(c) {
  const links = [];
  const s = c.slug;
  if (c.apk_size_mb) links.push(`<a class="btn" href="/api/file/${s}/output/${s}-release.apk">Download APK (${c.apk_size_mb} MB)</a>`);
  if (c.aab_size_mb) links.push(`<a class="btn" href="/api/file/${s}/output/${s}-release.aab">Download AAB (${c.aab_size_mb} MB)</a>`);
  if (c.has_icons) links.push(`<a class="btn" href="/api/file/${s}/store_icon_512.png" download="${s}_store_512.png">Store Icon 512px</a>`);
  document.getElementById('artifactLinks').innerHTML = links.join('');
}

async function triggerBuild(target, install) {
  await saveClient(false);
  await fetchJson('/api/build', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ slug: currentSlug, target, install }),
  });
  pollBuild();
}

async function pollBuild() {
  const st = await fetchJson('/api/build-status');
  document.getElementById('buildLogs').textContent = (st.logs || []).join('');
  const logBox = document.getElementById('buildLogs');
  logBox.scrollTop = logBox.scrollHeight;
  ['btnApk', 'btnAab', 'btnBoth', 'btnInstall'].forEach(id => document.getElementById(id).disabled = st.running);
  if (st.running) {
    setTimeout(pollBuild, 1200);
  } else {
    await loadClients(currentSlug);
  }
}

loadClients();
</script>
</body>
</html>
"""


class StudioHandler(BaseHTTPRequestHandler):
    def _send_json(self, code: int, obj: Any) -> None:
        raw = json.dumps(obj).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path

        if path == "/":
            raw = HTML_PAGE.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)
            return

        if path == "/api/clients":
            self._send_json(200, {"clients": list_clients(), "adb_devices": get_adb_devices()})
            return

        if path == "/api/build-status":
            with BUILD_LOCK:
                snapshot = dict(BUILD_STATE)
                snapshot["logs"] = list(BUILD_STATE["logs"])
            self._send_json(200, snapshot)
            return

        if path.startswith("/api/file/"):
            rel = path[len("/api/file/"):].strip("/")
            parts = rel.split("/", 1)
            if len(parts) == 2:
                slug = sanitize_slug(parts[0])
                sub_rel = parts[1]
                base_dir = (CLIENTS_DIR / slug).resolve()
                target = (base_dir / sub_rel).resolve()
                if str(target).startswith(str(base_dir)) and target.is_file():
                    ctype, _ = mimetypes.guess_type(str(target))
                    data = target.read_bytes()
                    self.send_response(200)
                    self.send_header("Content-Type", ctype or "application/octet-stream")
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return

        self.send_error(HTTPStatus.NOT_FOUND)

    def do_POST(self) -> None:
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length) if length > 0 else b"{}"
        try:
            data = json.loads(body.decode("utf-8"))
        except Exception:
            self._send_json(400, {"error": "Invalid JSON"})
            return

        if self.path == "/api/save-client":
            try:
                res = save_client_and_icons(data)
                self._send_json(200, res)
            except Exception as exc:
                self._send_json(400, {"error": str(exc)})
            return

        if self.path == "/api/build":
            slug = sanitize_slug(data.get("slug") or "")
            target = data.get("target") or "apk"
            install = bool(data.get("install"))
            if target not in ("apk", "appbundle", "both", "web"):
                self._send_json(400, {"error": "Invalid build target"})
                return
            started = run_build_async(slug, target, install)
            if not started:
                self._send_json(409, {"error": "Another build is already running"})
                return
            self._send_json(200, {"started": True, "slug": slug, "target": target})
            return

        self._send_json(404, {"error": "Not found"})


def main() -> None:
    parser = argparse.ArgumentParser(description="Nivanta White-Label App Studio")
    parser.add_argument("--seed-defaults", action="store_true", help="Generate default Nivanta launcher icons & pilot folder")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()

    seed_default_nivanta_icons()
    if args.seed_defaults:
        print("Generated default Nivanta icons in android/app/src/main/res and clients/nivanta_pilot.")
        return

    server = ThreadingHTTPServer(("127.0.0.1", args.port), StudioHandler)
    print(f"Nivanta White-Label App Studio running at http://127.0.0.1:{args.port}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
