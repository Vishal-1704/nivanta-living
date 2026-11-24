# Nivanta App — Design System ("Spatial Tactile Fintech")

## 1. Visual Identity & Aesthetic Direction
- **Design Language:** Spatial Tactile Fintech (`CRED × Revolut Metal × Airbnb + One UI 9.5 Live Now Bar + Apple Wallet Boarding Pass`).
- **Surface Hierarchy:**
  - **Primary Canvas:** Warm Alabaster Stone `#F3F1EC` (high daylight readability, zero clinical glare).
  - **Elevated Squircle Cards:** Pure White `#FFFFFF` with `24px–26px` corner radius and `1px` warm stone border `#E6E2DA`.
  - **Brushed Obsidian Metal Hero Cards:** Deep Carbon `#0B0D12` → `#161922` gradient with subtle top specular border and radial white-label accent glow.
  - **Floating Obsidian Dock & Now Bar:** `#0B0D12` at 92% opacity with capsule geometry (`999px` radius) and centered glowing brand orb.
- **White-Label Accent Presets (`<=10%` surface budget):**
  - Signal Orange `#F97316` (Default Flagship)
  - Electric Emerald `#10B981`
  - Hyper Indigo `#4F46E5`
  - Crimson Pulse `#E11D48`
  - Deep Teal `#0F766E`
- **Semantic Status Tokens (Never Overridden by Brand Color):**
  - `Paid / Verified / Occupied`: `#059669` on `#ECFDF5` (`#A7F3D0` border)
  - `Pending UTR / Notice / Token Hold`: `#D97706` on `#FFFBEB` (`#FDE68A` border)
  - `Due / Overdue / SLA Breached / Empty Loss`: `#DC2626` on `#FEF2F2` (`#FECACA` border)
  - `Vacant / Available`: `#0284C7` on `#F0F9FF` (`#BAE6FD` border)

## 2. Signature UX Mechanics
1. **One UI 9.5 "Now Bar" Live Pill:** Persistent top status capsule showing live actionable counts (`LIVE · 3 UTRs · 2 METERS`).
2. **Spatial Floor Blueprint Matrix:** Visual Floor pills (`FL 01`, `FL 02`) morphing a 2-column grid of Room Pods (`RM 201 · ⚡ 140 kWh`) containing interactive Bed Capsules (`Bed A · Paid`, `Bed B · Empty`).
3. **1-Thumb Triage Approval Deck:** Stacked card deck on Owner Approvals screen enabling 1-tap `Approve & Snap Next Card` across UPI UTRs, Sub-Meter Photos, Room Transfers, and Deposit Settlements.
4. **Perforated Resident Living Pass:** Boarding-pass card with dashed ticket divider, visual Roommate Electricity Split Bar (`You 50% | Roommate 50%`), scannable Owner UPI QR, and 1-tap `wa.me` shareable receipt card.
5. **100% Bilingual Parity (`EN ↔ शुद्ध हिंदी`):** Every label, sheet, form validator, and receipt switches cleanly with tabular numerals (`FontFeature.tabularFigures()`).
