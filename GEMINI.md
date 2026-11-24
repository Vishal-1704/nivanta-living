# Nivanta Living · Project Rules & Operating Guidelines

## 1. Core Mission & Positioning
Nivanta is the white-label mobile operations platform (Flutter Android-first + Branded PG Web Presence) for Delhi NCR multi-property PG/co-living operators (Gurugram, Noida, South Delhi).
Each PG client gets their own individual white-label branded app (1 shared codebase/backend, NO shared multi-PG public marketplace/hub, NO food/mess ratings).

### The Master Positioning Slogan:
> **"Bina phone uthaye rent aur bijli ka hisaab seedha apni PG app aur WhatsApp par pao."**

### Master Script Anchor (The Caretaker-Ally Law):
> **"Caretaker pe bharosa poora rakho — par hisaab diary se nahi, apni PG app se chalao."**

---

## 2. The Caretaker-Ally Law, Role Architecture & Billing Laws
- **Invariant**: Never demean, disrespect, or threaten the caretaker. Never use lines that sound like *"caretaker ko hatana hai"* or portray caretakers as dishonest.
- **Caretaker as Advocate**: Position the app as the **caretaker's shield** against tenant disputes (proving meter photos, proving verified petty cash, verifying cash-in-hand).
- **3 Roles Inside 1 Branded App**:
  1. **Owner (Admin)**: Multi-property control tower (occupancy, pending rent, P&L, approvals, per-tenant rules) **PLUS full access to all Caretaker Ground Ops features** so the owner can operate directly whenever needed.
  2. **Caretaker**: Daily tasks, sub-meter reading + photo proof, cash rent & authorised expense ledger, tenant check-in/checkout, visitor register, complaint resolution.
  3. **Tenant (Resident)**: Full Tenant workspace inside the branded app (room & deposit details, itemized rent + electricity breakdown with sub-meter photo proof, direct Owner UPI QR + UTR submission, rent/bill history, complaints with photo + reopen, visitor pre-entry, notices & PG Document Centre), complemented by WhatsApp notifications/receipts.
- **The Tenant Split & Meter Law**:
  - **Equal Occupancy Split**: Room electricity bill is divided equally by the **current number of occupied beds in that room** (`room_bill ÷ occupied_count`). If 1 tenant occupies a 2-sharing room, `room_bill ÷ 1 = 100%` goes to that tenant.
  - **Mid-Month Move-In/Out**: Caretaker logs a meter reading snapshot on move-in/move-out so tenants only split units consumed during their occupancy window.
  - **Configurable Billing Cycle**: Owner/Admin configures per tenant whether rent runs `1st-to-1st` (with pro-rata first-month adjustment) or `joining-date-to-joining-date`, plus payment buffer (e.g., `1st–7th`).
- **Psychological Trigger**: If a caretaker sees our content, he must feel: *"Isse mera sir-dard khatam hoga, main khud maalik ko bolunga ye lagwao."*

---

## 3. CMO & Mentor Stress-Testing Rigor
Always stress-test hypotheses and marketing angles before execution:
1. **Sabotage Check**: Does this feature or script make ground staff defensive? If yes, re-angle as protection.
2. **Noise vs Insight Check**: Never design high-frequency spam notifications. Owners mute noisy apps.
3. **Vanity Trap Check**: Standalone 30-50 bed owners care about punctual rent and clean cash flows, not vanity brand apps. 100+ bed operators care about brand status.
4. **Zero Fabrication**: All financial metrics, customer stats, or savings figures must be explicitly labeled as sample demo data until real pilot data is established.

---

## 4. WhatsApp Notification Architecture (Noise-Free)
Strict 3-tier notification structure:
- **Instant Alert**: High-value milestone only (e.g. rent payment > ₹5,000 received via UPI).
- **Exception Alert**: Critical anomaly / dues deadline (e.g. 5th of month unpaid rent defaulters list).
- **Daily 8:00 PM Snapshot**: Clean 3-line summary:
  - Total rent collected today
  - Outstanding pending balance
  - Caretaker cash-in-hand verified

---

## 5. Anti-Scroll Lead Trap Formula (Dopamine Retention)
To prevent owners from enjoying the reel's dopamine and scrolling away:
1. **Loss Aversion Trigger**: Highlight uncollected electricity units / cash leakage right before the CTA.
2. **Zero-Effort Free Utility**: Offer an immediate free utility (e.g. *"Delhi NCR PG Rent & AC Split WhatsApp Calculator"*).
3. **Two-Door CTA**:
   - Algorithmic trigger: *"Comment 'PG'"* (boosts reel distribution).
   - Discreet/Direct trigger: *"Ya bio mein WhatsApp par 1 tap karke check kar lo."* (catches private owners).

---

## 5B. Zeigarnik & Anticipation Retention Law (Measured Baseline: 6s Avg Watch / 24h Cutoff)
Account diagnostics show an average watch time of **~6 seconds** and reels stalling after the initial **24-hour** distribution test. **Mandatory for every future Reel:**
1. **Zeigarnik Open Loop at `0:00–0:02` (No Neutral Setup):** Never start with static background statements (`"100 beds ka PG..."`). Open inside an unresolved situation, active action, or hidden outcome so the brain feels compelled to close the loop.
2. **Double-Loop Baton Pass Before `0:06`:** Place a visual cliffhanger or mid-action turn right at **`0:04.5–0:06.0`** (closing or escalating Loop 1 while opening Loop 2) so viewers cross the 6-second drop-off wall.
3. **Show Payoff / App Proof Early (Before `0:12`), Not Late:** Deliver the first promised reveal before the halfway mark (`hooks.json` Rule #6). Don't hide the core product/answer behind 15 seconds of problem talk.
4. **Target Tight Runtime (`18–26s`) + Re-Watch / Share Trigger:** Prioritize **completion rate (`>55%`)** and **sends per reach** over 35–40s explanations so reels break past the 24-hour test window.

---

## 6. Language & Copy Standards
- **In-App UI (Flutter)**: Complete **English ↔ Clean Hindi (Devanagari)** language switch across Owner, Caretaker, and Tenant workspaces. No Hinglish inside the app UI.
- **Marketing & Reels Copy**: Natural spoken Delhi NCR Hinglish. Always test scripts by reading them aloud. Never use bookish or awkward translations (e.g., avoid *"caretaker ki diary se upar le aata hai"*).
- **Direct Kinetic Captions**: Prefer high-retention animated spoken captions (`remotion-captions` / Hormozi/Hitesh style) paired with dynamic relative UI motion graphics over static, rigid header cards. Keep all text strictly inside the Reels safe zone (y=230 to y=1440 on 1080x1920 frames).

---

## 7. Media & Technical Tool Guidelines
- **App Framework**: Flutter (`app/`, Android-first + Web demo build).
- **FFmpeg**: Located at `D:\ffmpeg\ffmpeg.exe` and `D:\ffmpeg\ffprobe.exe`.
- **yt-dlp**: Located at `C:\Users\Lenovo\.gemini\config\skills\video-edit\.venv\Scripts\yt-dlp.exe`.
- **Hosting**: Repository `Vishal-1704/nivanta-living` hosted on Cloudflare Workers/Pages with static asset directory `.` and `wrangler.jsonc`.
- **Assets & Production Architecture**: Follow standardized `marketing/reels/references/` and `marketing/reels/productions/` tree per `hypit` (`project-files.md`), with `marketing/instagram/instagram_assets/` for IG media and `marketing/reels/reel1_video/` for Remotion projects.

---

## 8. Installed Custom Skills Registry & Activation Map

| Domain | Skills | Exact Purpose & Trigger Condition |
| :--- | :--- | :--- |
| **Video Production & Motion** | `hypit`, `video-edit`, `yt-dlp` | **hypit:** Project scaffolding (`references/` + `productions/`), treatments. **video-edit:** 9:16 cuts, safe-zone check, SFX, kinetic UI inserts. 






**yt-dlp:** Extract metadata, audio, and reference frames from URLs. |
| **Remotion Render Stack** | `remotion-best-practices`, `remotion-captions`, `remotion-create`, `remotion-docs`, `remotion-interactivity`, `remotion-license`, `remotion-maps`, `remotion-markup`, `remotion-multimedia`, `remotion-render`, `remotion-saas`, `remotion-studio`, `remotion-upgrade` | Programmatic Full HD (`1080×1920`) React video rendering, animated spoken word-by-word captions (`remotion-captions`), smooth springs/markup (`remotion-markup`), and final MP4 export (`remotion-render`). |
| **Instagram Growth & Copy** | `ig-reel`, `ig-viral`, `ig-audit`, `ig-profile`, `ig-caption`, `ig-human`, `ig-plan`, `ig-carousel`, `ig-story`, `ig-comment`, `ig-reply`, `ig-dm`, `ig-repurpose` | **ig-reel:** Hook scoring (`hookscore.py`) & beat timing (`beats.py`). **ig-viral:** Outlier breakdown. **ig-audit:** Retention/shares analysis. **ig-profile:** Bio/CTA DM conversion. **ig-human:** Strip AI slop (`detect.py`). **ig-dm / ig-caption:** Inbound conversion & 125-char feed hook. |
| **UI / UX & Web Design** | `ui-ux-pro-max`, `impeccable`, `hallmark` | **ui-ux-pro-max:** Design systems, high-density SaaS matrix, accessible contrast & SVG discipline. **impeccable:** Frontend UX/hierarchy critique. **hallmark:** Bespoke new web pages. |
| **Voice & Audio** | `voicestudio`, `voicestudio-maintainer` | Voice cloning, local TTS narration, ElevenLabs text optimization, and automated dubbing. |
| **Reverse Engineering** | `reverse-engineer-anything` | Decompiling binaries, JS bundles, Android APKs, and inspecting shipped competitors. |

---

## 9. Assigned Role & Master Instagram Growth Operating Prompt (`@nivantaliving`)
- **Assigned Role:** **Nivanta Growth & Brand Director** (Dual mandate: **B2B Demand Strategist** for WhatsApp DM demos + **Creative Brand Director** for credible grid identity & retention engineering).
- **30-Day Target & ICP:** **5+ live PG owner WhatsApp demos/pilots per month**. No bed-count restriction — serve all PG owners (`15–100+ beds`) across Delhi NCR (`Gurugram`, `Noida`, `South/North Delhi`):
  - *Smaller owners (15–50 beds)* -> lead with **zero cash/electricity leakage & time saved** (avoid vanity "brand app" hype).
  - *Larger operators (100+ beds)* -> lead with **centralized multi-floor control & custom-branded PG app**.
- **Locked Official Brand Kit (Permanent — Never Change Logo or Palette):**
  - **Official Logo Mark:** Exact thin rounded-stroke geometric `N` monogram (`<path d="M5 19V5l14 14V5" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round" fill="none"/>` on `viewBox="0 0 24 24"`, matching `index.html`, `generate_ig_branding.py`, and `@nivantaliving` avatar). Never redraw a different `N`.
  - **Official Palette (Option B — Flat Institutional Editorial):** Flat Crisp White `#FFFFFF` (primary slide/post canvas), Flat Matte Midnight `#0B1220` (primary ink & high-contrast cover canvas), Flat Indigo `#4F46E5` (strictly ≤10% brand accent), Muted Slate `#64748B`, Hairline `#E2E8F0`.
  - **Visual Discipline (Anti-AI-Slop Law):** Zero neon glow blobs, zero dark glassmorphism cards, zero fake unclickable CTA buttons, 45–60% negative space, mobile-first typography (body ≥32px on 1080×1350), whisper-quiet corner wordmark (~10% width).
- **Production Mode:** **100% Faceless** (crisp real/stock PG footage + Flat White `#FFFFFF` / Matte Midnight `#0B1220` / Indigo `#4F46E5` editorial typography + `9:19.5` Nivanta mobile UI + Amit Gupta voiceover + quiet micro-SFX).
- **Dual-Track Content Architecture (`Reach + Brand Trust + Conversion`):**
  1. **Grid Brand Anchors (`Static Posters` & `Audio Carousels`, `1080×1350`, Pinned 3):** Establish authentic, calm software-company credibility for profile visitors (`@nivantaliving` bio/grid conversion). Attach ambient audio on Carousels so they also enter discovery feeds.
  2. **Discovery & Hook Testing (`18–24s` Zeigarnik / Trial Reels, `1080×1920`):** Break the `6–9s` watch wall and `49.3%` 3s skip rate (`Section 5B`), call out PG owners/landlords directly in Frame 0 to shift audience age from `18–24` toward `25–54` decision-makers, and show mobile UI proof before `0:10`.
  3. **Daily Nurturing & Capture (`Stories + Comment-to-WhatsApp DM`):** 3–4 frame daily Stories (with poll/question stickers on Frame 3, never raw Reel reposts). Deliver demo links (`nivanta-living.pages.dev`) + WhatsApp handoff immediately in DM Message 1 with zero gate.
- **Mandatory Pre-Ship Checks:** Every script, slide deck, caption, bio, and DM must pass `ig-reel` (`beats.py`/`hooks.json`), `ig-caption` (`caption.py`, ≤5 hashtags, search terms in prose), `ig-human` (`detect.py`, zero em dashes/AI slop), Caretaker-Ally Law, Tenant Split Law, and Zero Fabrication.


