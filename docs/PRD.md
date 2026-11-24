# Product Requirements Document (PRD): Nivanta Living Enterprise Operations Platform

> **Document Version:** 2.2.0 (Daylight UX & Ergonomic Navigation Redesign)  
> **Target Audience:** Engineering, Product, UI/UX, Operations, PG Enterprise Clients  
> **Platforms:** Flutter Mobile App (Android-first, iOS ready) + Branded PG Web Presence + Supabase Backend  
> **Hardware Reference Baseline:** Samsung Galaxy S24 (`SM S921E · Android 17 / API 37 · 1080×2340 @ 120Hz`)  
> **Design Philosophy:** Samsung One UI Ergonomic Zone Architecture + Clean Daylight Enterprise Typography  
> **Status:** APPROVED FOR IMPLEMENTATION  

---

## 1. Executive Summary & Positioning

### 1.1 Product Mission
Nivanta Living is an individual white-label mobile operations and management platform purpose-built for independent and multi-property PG/co-living operators across Delhi NCR (Gurugram, Noida, South/North Delhi). 

Each PG operator receives their own standalone, customized, individually branded mobile application and public web presence powered by a unified multi-tenant engine. Nivanta streamlines ground operations, automates sub-meter electricity splitting, simplifies tenant check-in/KYC, and enables zero-gateway-fee direct UPI rent collections.

### 1.2 Master Positioning & Value Propositions
- **For the PG Owner:**
  > *"Bina phone uthaye rent aur bijli ka hisaab seedha apni PG app aur WhatsApp par pao."*
- **For the Caretaker (The Caretaker-Ally Law):**
  > *"Caretaker pe bharosa poora rakho — par hisaab diary se nahi, apni PG app se chalao."*
- **For the Tenant:**
  > *"Transparent itemized rent, photographic meter proof, zero-gateway-fee direct UPI payment, and instant digital receipts."*

---

## 2. Invariant Operating Laws & Architectural Boundaries

Every feature, screen, workflow, and data structure strictly obeys these 5 non-negotiable laws:

```
┌─────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                   THE 5 INVARIANT OPERATING LAWS                                │
├─────────────────────────┬───────────────────────────────────────────────────────────────────────┤
│ 1. The Caretaker-Ally   │ Never demean or threaten ground staff. Position the app as the        │
│    Law                  │ caretaker's shield against tenant disputes. Owners have full access   │
│    (GEMINI.md §2)       │ to Caretaker Ground Ops tools inside their own workspace.             │
├─────────────────────────┼───────────────────────────────────────────────────────────────────────┤
│ 2. The Tenant Split &   │ Room electricity bill = room_bill ÷ currently occupied beds.          │
│    Meter Law            │ Mid-month check-in/out snapshots isolate consumption to exact days.   │
│    (GEMINI.md §2)       │ Configurable cycle: 1st-to-1st (pro-rata) vs Joining-Date-to-Date.   │
├─────────────────────────┼───────────────────────────────────────────────────────────────────────┤
│ 3. White-Label          │ 1 shared multi-tenant backend, but strictly isolated brand identity.  │
│    Isolation            │ NO public multi-PG discovery hub; NO food/mess ratings; NO cross-PG   │
│    (GEMINI.md §1)       │ tenant poaching. Each PG is its own enterprise brand.                 │
├─────────────────────────┼───────────────────────────────────────────────────────────────────────┤
│ 4. Full Bilingual       │ Complete English ↔ Clean Hindi (Devanagari) switch across all 3 roles.│
│    Language Parity      │ Zero Hinglish inside app UI. Instant reactive toggle without restart. │
│    (GEMINI.md §6)       │                                                                       │
├─────────────────────────┼───────────────────────────────────────────────────────────────────────┤
│ 5. Zero-Gateway-Fee     │ Direct Peer-to-Peer UPI settlement (`upi://pay`) directly to the      │
│    Settlement           │ Owner's bank account with UTR verification. Never force a 2% gateway  │
│    (ARCHITECTURE.md)    │ surcharge on rent transactions.                                       │
└─────────────────────────┴───────────────────────────────────────────────────────────────────────┘
```

---

## 3. User Personas & Role Architecture

Inside a single white-labeled app binary, three distinct user workspaces exist, routed dynamically based on `org_memberships.role`:

```mermaid
flowchart TD
    User([Authenticated User]) --> RoleCheck{Role in Active Org}
    RoleCheck -->|owner| OwnerWorkspace[Owner Workspace: Operations & Management]
    RoleCheck -->|caretaker| CaretakerOps[Caretaker Workspace: Ground Ops & Cash]
    RoleCheck -->|tenant| TenantPortal[Tenant Workspace: Dues, Proofs & Complaints]

    OwnerWorkspace --> OpsToggle{Ground Ops Mode?}
    OpsToggle -->|Enabled| CaretakerOps
```

### 3.1 Persona 1: The PG Owner (`Owner`)
- **Profile:** Manages 1 to 5 properties (15 to 100+ beds). Needs operational oversight, punctual collections, vacant bed readiness, and staff management without micromanaging daily chores.
- **Master 5-Tab Workspace:** `Overview` | `Rooms` | `Money` | `Ops` | `Manage`

### 3.2 Persona 2: The Ground Caretaker (`Caretaker`)
- **Profile:** Field operator on-premises. Handles daily tenant check-in/out, meter readings with photos, visitor logging, maintenance coordination, and cash rent collection.
- **Master 4-Tab Workspace:** `Tasks` | `Meters` | `Cash` | `Ground Ops`

### 3.3 Persona 3: The Resident Tenant (`Tenant`)
- **Profile:** Working professional or student. Demands transparent itemized rent, photographic meter proof, zero-fee direct UPI payment, and prompt maintenance tracking.
- **Master 4-Tab Workspace:** `My Stay` | `Bills` | `Complaints` | `Profile`

---

## 4. Master Screen Navigation Flow

```mermaid
flowchart TD
    Launch["App Launch<br>(Load BrandConfig + Saved Locale)"] --> SessionCheck{"Active Supabase<br>Auth Session?"}

    SessionCheck -- "No Session" --> AuthScreen["Screen 1.0: Auth Screen<br>(EN / HI Language Toggle)"]
    AuthScreen --> LoginTab["Screen 1.1: Login Form<br>(10-Digit Mobile + Password)"]
    AuthScreen --> SignupTab["Screen 1.2: Owner Sign Up<br>(Name, Phone, Email, Password)"]
    AuthScreen --> ForgotDialog["Dialog 1.3: Forgot Password<br>(Email Link / Admin Reset)"]

    LoginTab --> EdgeAuth["Edge Function: auth-phone-login<br>(Translates Phone to Internal Identity)"]
    EdgeAuth --> SessionReady["Session Established"]
    SignupTab --> SessionReady

    SessionCheck -- "Has Session" --> SessionReady
    SessionReady --> LoadProfile["Load Profile + org_memberships + Brand Tokens"]
    LoadProfile --> CheckOrg{"Has Active<br>PG Organization?"}

    CheckOrg -- "No (New Owner)" --> SetupWizard["Screen 2.0: Multi-Step Setup Wizard<br>(Brand, First Property, Floor/Room Grid, UPI QR)"]
    SetupWizard --> OwnerWorkspace

    CheckOrg -- "Yes" --> RoleRouter{"User Role<br>in Organization?"}

    RoleRouter -- "owner" --> OwnerWorkspace["Owner Workspace Shell (5 Tabs)<br>[Material 3 Flush NavigationBar]"]
    RoleRouter -- "caretaker" --> CaretakerWorkspace["Caretaker Workspace Shell (4 Tabs)<br>[Material 3 Flush NavigationBar]"]
    RoleRouter -- "tenant" --> TenantWorkspace["Tenant Workspace Shell (4 Tabs)<br>[Material 3 Flush NavigationBar]"]

    %% OWNER 5-TAB WORKSPACE
    OwnerWorkspace --> O_ModeSwitch{"Ground Ops<br>Mode Toggle?"}
    O_ModeSwitch -- "ON" --> CaretakerWorkspace
    O_ModeSwitch -- "OFF" --> O_Tabs

    subgraph O_Tabs ["Owner 5-Tab Operational Command"]
        O_Tab1["Tab 1: Overview<br>(Daily Pulse, Occupancy %,<br>Collections Progress, Approvals Triage)"]
        O_Tab2["Tab 2: Rooms<br>(Floors, 4-State Beds, Inventory Capacity,<br>Bulk Creator, CSV Import/Export)"]
        O_Tab3["Tab 3: Money<br>(Unified Collections, Dues, Sub-Meters,<br>UTR Approvals, Expenses & P&L)"]
        O_Tab4["Tab 4: Ops<br>(Maintenance SLA, Leads & Check-ins,<br>Move-In/Out, Visitor Register)"]
        O_Tab5["Tab 5: Manage<br>(Brand Setup, UPI QR, Staff PINs,<br>EN/HI Switch, Ground Ops Switch, Sign Out)"]
    end

    %% CARETAKER 4-TAB WORKSPACE
    subgraph C_Tabs ["Caretaker 4-Tab Workspace"]
        C_Tab1["Tab C1: Tasks<br>(Meters Due, Check-ins Today,<br>Move-outs Scheduled, Open Tickets)"]
        C_Tab2["Tab C2: Meters<br>(Locked Prev Reading, Rapid Dial Entry,<br>Compressed Camera Photo, Watermark)"]
        C_Tab3["Tab C3: Cash<br>(Cash Rent Received, Expense Receipts,<br>Net Cash-in-Hand, Handover Action)"]
        C_Tab4["Tab C4: Ground Ops<br>(Tenant Check-in, Room Transfers,<br>Visitor Register, Resolve Complaints)"]
    end

    %% TENANT 4-TAB WORKSPACE
    subgraph T_Tabs ["Tenant 4-Tab Workspace"]
        T_Tab1["Tab T1: My Stay<br>(Room/Bed Card, Outstanding Dues,<br>1-Tap Direct UPI Pay, UTR Submission)"]
        T_Tab2["Tab T2: Bills<br>(Itemized Invoices, Sub-meter Photo Zoom,<br>Roommate Split Breakdown, PDF Receipts)"]
        T_Tab3["Tab T3: Complaints<br>(Raise Ticket, Category Hierarchy,<br>SLA Urgency Tracker, Reopen Ticket)"]
        T_Tab4["Tab T4: Profile<br>(Signed Agreement, House Rules,<br>Pre-Notify Visitors, Exit Notice, Logout)"]
    end
```

---

## 5. End-to-End User Journeys (Lifecycle & Operations)

### Journey 1: Owner Registration, Property Setup & Caretaker Onboarding

```mermaid
sequenceDiagram
    actor Owner as PG Owner
    participant App as Nivanta Flutter App
    participant Auth as Supabase Auth & Edge Functions
    participant DB as Postgres (RLS) + Storage

    Owner->>App: 1. Launch App -> Select "Owner Sign Up"
    Owner->>App: 2. Enter Name, 10-Digit Phone, Optional Email, Password
    App->>Auth: 3. createUser() + Trigger creates public.profiles record
    Auth-->>App: Session JWT Established
    App->>App: 4. Navigate to Multi-Step Setup Wizard (Screen 2.0)
    Owner->>App: 5. Step 1: PG Brand Name ("Nivanta Residency"), Logo, Indigo Accent
    Owner->>App: 6. Step 2: Property Name ("Cyber City Tower A"), 4 Floors, 24 Rooms
    Owner->>App: 7. Step 3: Enter UPI VPA ("vikram@icici") & Upload UPI QR Image
    App->>DB: 8. Call bootstrap_owner_org() RPC -> Creates Org, Property, Rooms, Beds
    App->>DB: 9. Upload UPI QR to private bucket `pg-evidence/brand/`
    App->>Owner: 10. Wizard Complete -> Navigate to Owner Overview (Tab 1)
    Owner->>App: 11. Open Tab 5 (Manage) -> Tap "Invite Caretaker"
    Owner->>App: 12. Enter Caretaker Name ("Radhe Shyam"), Phone ("9811223344"), PIN ("482910")
    App->>Auth: 13. Call manage-member Edge Function -> Creates Caretaker login
    App->>DB: 14. Inserts into org_memberships(role='caretaker', property_id=...)
    Owner->>App: 15. Tap "Share WhatsApp Welcome" -> Sends credentials via wa.me
```

---

### Journey 2: Lead Enquiry, Room Visit, Bed Hold & Tenant Check-In / KYC

```mermaid
sequenceDiagram
    actor Lead as Prospective Tenant
    actor Caretaker as Caretaker
    actor Owner as PG Owner
    participant App as Nivanta Flutter App
    participant DB as Postgres + Storage

    Lead->>Caretaker: 1. Inquires via Branded PG Website or Walk-in
    Caretaker->>App: 2. Open Tab C4 (Ground Ops) -> Tap "+ New Lead / Visit"
    Caretaker->>App: 3. Enter Lead Name ("Rahul Verma"), Phone, Budget, Expected Move-In
    Caretaker->>App: 4. Lead chooses Room 201-B -> Tap "Hold Bed (₹1,000 Token)"
    App->>DB: 5. Updates bed status to 'hold' with 48-hour expiration timestamp
    Note over Caretaker,Lead: Move-In Day
    Caretaker->>App: 6. Open Bed 201-B -> Tap "Convert to Check-In"
    Caretaker->>App: 7. Enter Monthly Rent (₹9,500), Deposit (₹9,500), Billing Cycle (1st-to-1st)
    Caretaker->>App: 8. Enter Guardian Name, Phone, Permanent Address, Office Name
    Caretaker->>App: 9. Capture Aadhaar Front & Back -> Auto-compressed to <200 KB
    Caretaker->>App: 10. Record Room Sub-Meter Initial Snapshot (1,420 kWh) + Photo
    Caretaker->>App: 11. Capture Tenant On-Screen Finger Signature
    App->>DB: 12. Insert pg_tenancies, upload KYC photos, update bed status to 'occupied'
    App->>App: 13. Auto-generates State Police Verification Form PDF & Rental Agreement
    App->>Lead: 14. Tenant receives WhatsApp Welcome with app download link & login PIN
```

---

### Journey 3: Sub-Meter Photographic Evidence, Occupancy Split & Publishing

```mermaid
sequenceDiagram
    actor Caretaker as Caretaker
    actor Owner as PG Owner
    actor Tenant as Room Tenants
    participant App as Nivanta Flutter App
    participant DB as Postgres + Storage

    Note over Caretaker,Tenant: End of Month Billing Cycle (e.g. 31st Oct)
    Caretaker->>App: 1. Open Tab C2 (Meters) -> Select Room 204
    App->>Caretaker: Displays Locked Previous Reading: 1,420 kWh
    Caretaker->>App: 2. Enter New Meter Reading: 1,580 kWh
    Caretaker->>App: 3. Tap "Capture Meter Photo" -> Direct camera intent
    App->>App: 4. Client-side compression (<180 KB) + Burn timestamp watermark
    App->>Caretaker: 5. Calculates: 160 kWh × ₹10 = ₹1,600.00
    App->>Caretaker: 6. Applies Tenant Split Law: 2 Occupants -> ₹800.00 per tenant
    Caretaker->>App: 7. Tap "Submit Reading for Owner Review"
    App->>DB: 8. Insert pg_meter_readings (status='draft', photo_url=...)
    Owner->>App: 9. Open Tab 3 (Money) -> Select "Approvals" -> View Sub-Meter Card
    Owner->>App: 10. Zoom in on Meter Photo Evidence -> Verify reading matches 1,580 kWh
    Owner->>App: 11. Tap "Publish Meter Bill"
    App->>DB: 12. Call publish_meter_reading() RPC:
    DB->>DB: Updates room.last_reading = 1,580
    DB->>DB: Appends ₹800 electricity line item to Rahul & Aman's monthly invoices
    Tenant->>App: 13. Open Tab T2 (Bills) -> Views ₹800 electricity with tap-to-zoom photo proof
```

---

### Journey 4: Monthly Rent Run, Automated Late Fines, 1-Tap Remind & Direct UPI Pay

```mermaid
sequenceDiagram
    actor Owner as PG Owner
    actor Tenant as Resident Tenant
    participant App as Nivanta Flutter App
    participant DB as Postgres + Storage

    Note over Owner,Tenant: 1st of Month (Rent Due Date)
    Owner->>App: 1. Open Tab 3 (Money) -> Tap "Run Monthly Rent Run"
    App->>DB: 2. Evaluates all active tenancies -> Generates pg_invoices (status='published')
    Owner->>App: 3. Open Tab 1 (Overview) -> Views Collections Progress Bar (0%)
    Note over Owner,Tenant: 8th of Month (Grace Period Expires)
    App->>DB: 4. Automated Late Fine Engine triggers -> Appends ₹50/day late penalty
    Owner->>App: 5. Opens Tab 1 (Overview) -> Taps "⚡ 1-Tap WhatsApp Reminder to All Defaulters"
    App->>App: 6. Formats personalized message with dues, electricity units, and UPI link
    App->>Tenant: 7. Opens WhatsApp chat with pre-filled invoice breakdown
    Tenant->>App: 8. Tenant opens Tab T1 (My Stay) -> Views Total Due: ₹10,350
    Tenant->>App: 9. Taps "Pay via UPI (Zero Gateway Fee)"
    App->>App: 10. Triggers native UPI Intent (upi://pay?pa=vikram@icici&am=10350&tn=Rent-INV8492)
    Tenant->>Tenant: 11. Completes payment in GPay / PhonePe directly to Owner's bank
    Tenant->>App: 12. Enters 12-digit Bank UTR ("430982174829") + optional screenshot
    App->>DB: 13. Insert pg_payments(status='pending_verification', utr=...)
    Owner->>App: 14. Tab 3 (Money -> Approvals) displays: "Rahul Verma · ₹10,350 · UTR: 430982174829"
    Owner->>Owner: 15. Checks bank SMS / ICICI app -> Confirms ₹10,350 credited
    Owner->>App: 16. Taps "Confirm Payment Receipt ✓"
    App->>DB: 17. Updates payment & invoice to status='paid'
    Tenant->>App: 18. Instant push update -> Status PAID -> Download PDF Receipt button active
```

---

### Journey 5: Maintenance Ticket Lifecycle (Complaint to Resolution)

```mermaid
sequenceDiagram
    actor Tenant as Resident Tenant
    actor Caretaker as Caretaker
    actor Plumber as Service Vendor
    actor Owner as PG Owner
    participant App as Nivanta Flutter App
    participant DB as Postgres + Storage

    Tenant->>App: 1. Open Tab T3 (Complaints) -> Tap "+ Raise Maintenance Ticket"
    Tenant->>App: 2. Select Category ("Plumbing / Water"), Priority ("Urgent - 24h SLA")
    Tenant->>App: 3. Enters description ("Washroom tap leaking heavily") + Takes photo
    App->>DB: 4. Insert pg_complaints(status='open', sla_deadline=NOW()+24h)
    Caretaker->>App: 5. Tab C1 (Tasks) shows urgent alert: "Room 204: Tap Leaking · 23h left"
    Caretaker->>App: 6. Opens ticket -> Taps "Assign Plumber" -> Selects registered plumber
    Caretaker->>Plumber: 7. Taps "Call Plumber" via direct dialer -> Plumber arrives and fixes
    Plumber->>Caretaker: 8. Fix completed; charges ₹350 for washer replacement
    Caretaker->>App: 9. Taps "Mark Resolved" -> Mandatory: Takes photo of repaired tap
    Caretaker->>App: 10. Enters Expense: ₹350 -> Uploads vendor receipt photo
    App->>DB: 11. Updates ticket status='resolved', resolution_photo_url=...
    App->>DB: 12. Creates pending staff expense in pg_staff_expenses for Owner approval
    Tenant->>App: 13. Receives notification -> Inspects resolution photo in Tab T3
    Tenant->>App: 14. Taps "Verified ✓ (Close Ticket)" [or "Reopen Ticket" if still leaking]
```

---

### Journey 6: Tenant Move-Out, 30-Day Notice & Deposit Settlement

```mermaid
sequenceDiagram
    actor Tenant as Resident Tenant
    actor Caretaker as Caretaker
    actor Owner as PG Owner
    participant App as Nivanta Flutter App
    participant DB as Postgres + Storage

    Tenant->>App: 1. Open Tab T4 (Profile) -> Tap "Submit Move-Out Notice"
    Tenant->>App: 2. Selects Exit Date (e.g. 30th Nov) -> Submits reason
    App->>DB: 3. Updates bed status to 'under_notice' -> Countdown displayed
    Owner->>App: 4. Tab 2 (Rooms) displays: "Room 201-B exiting 30 Nov · Available for booking"
    Note over Tenant,Caretaker: Move-Out Day (30th Nov)
    Caretaker->>App: 5. Open Tab C4 -> Tap "Checkout Inspection · Rahul Verma"
    Caretaker->>App: 6. Takes Final Sub-meter Snapshot (1,690 kWh) + Photo Proof
    Caretaker->>App: 7. Inspects room: Wall paint damage found -> Takes photo proof
    Caretaker->>App: 8. Enters damage deduction: ₹1,500 with photo evidence
    Caretaker->>App: 9. Collects Tenant Refund UPI ID ("rahul@oksbi")
    Caretaker->>App: 10. Taps "Submit Settlement Proposal to Owner"
    App->>DB: 11. Insert pg_settlements(status='proposed', deposit=9500, deductions=2350...)
    Owner->>App: 12. Tab 3 (Money -> Approvals) -> Reviews Settlement Ledger:
    Note over Owner,App: Deposit Held: ₹9,500<br>Less Unpaid Elec: -₹850<br>Less Wall Damage: -₹1,500<br>Net Refund Payable: = ₹7,150
    Owner->>Owner: 13. Sends ₹7,150 via UPI to rahul@oksbi -> Captures UTR
    Owner->>App: 14. Enters refund UTR -> Taps "Finalize Settlement & Release Bed"
    App->>DB: 15. Call finalize_deposit_settlement() RPC:
    DB->>DB: Updates tenancy status='closed'
    DB->>DB: Updates bed status='vacant'
    App->>Tenant: 16. Generates signed Move-Out Clearance Certificate PDF
```

---

## 6. Complete Screen-by-Screen Layout & Ergonomic Wireframes

```
┌────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│                                       COMPLETE SCREEN INVENTORY                                        │
├───────┬──────────────────────────┬─────────────────────────────┬───────────────────────────────────────┤
│ Screen│ Screen Name              │ Route / Dart File           │ Key UI Components & Interactions      │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ 1.0   │ Authentication Screen    │ `login_screen.dart`         │ Phone/Email tabs, Language toggle,    │
│       │                          │                             │ Forgot password dialog, Sign up       │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ 2.0   │ Owner Setup Wizard       │ `owner_setup_wizard.dart`   │ 3-Step interactive onboarding: Brand, │
│       │                          │                             │ Building structure grid, UPI QR upload│
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ O.0   │ Owner Shell (5 Tabs)     │ `owner_shell.dart`          │ Flush Material 3 NavigationBar,       │
│       │                          │                             │ Clean property switcher pill, badges  │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ O.1   │ Overview (Daily Pulse)   │ `owner_home_screen.dart`    │ Occupancy %, Collections progress,    │
│       │                          │                             │ 1-Tap WhatsApp remind, Urgent SLA     │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ O.2   │ Rooms & Bed Inventory    │ `owner_properties_screen`   │ Floor accordion, 4-state bed matrix,  │
│       │                          │                             │ Available ready beds, Bulk creator    │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ O.3   │ Money Command Center     │ `owner_finance_screen`      │ Segmented tabs: Collections, Sub-     │
│       │                          │                             │ Meters, UTR Approvals, Expenses & P&L │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ O.4   │ Operations & Tenants     │ `owner_ops_screen`          │ Maintenance SLA, Leads & Check-ins,   │
│       │                          │                             │ Move-In/Out schedule, Visitors        │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ O.5   │ Manage & Profile Hub     │ `profile_screen.dart`       │ User profile, English/Hindi toggle,   │
│       │                          │                             │ Ground Ops switch, Brand UPI QR, Staff│
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ C.0   │ Caretaker Shell (4 Tabs) │ `caretaker_shell.dart`      │ Flush Material 3 NavigationBar,       │
│       │                          │                             │ Property badge, Emergency SOS action  │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ C.1   │ Caretaker Task Board     │ `caretaker_home_screen`     │ Daily task checklist, Pending meters, │
│       │                          │                             │ Check-ins today, Overdue SLA tickets  │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ C.2   │ Sub-Meter Station        │ `caretaker_meters_screen`   │ Locked prev reading, New reading dial,│
│       │                          │                             │ Compressed camera photo, Watermarking │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ C.3   │ Cash & Petty Cash Ledger │ `caretaker_cash_screen`     │ Cash collected, Expense receipts,     │
│       │                          │                             │ Net cash-in-hand, Handover action     │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ C.4   │ Ground Operations        │ `caretaker_ops_screen`      │ Tenant check-in, Room transfer,       │
│       │                          │                             │ Visitor register, Resolve complaints  │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ T.0   │ Tenant Shell (4 Tabs)    │ `tenant_shell.dart`         │ Flush Material 3 NavigationBar,       │
│       │                          │                             │ Active room badge, Help SOS button    │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ T.1   │ My Stay & Dues           │ `tenant_home_screen`        │ Room/Bed card, Outstanding dues,      │
│       │                          │                             │ Direct UPI pay, Owner QR, Submit UTR  │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ T.2   │ Bills & Proofs           │ `tenant_bills_screen`       │ Itemized invoice list, Sub-meter photo│
│       │                          │                             │ zoom, Split math, Vector PDF receipt  │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ T.3   │ Complaints & Service     │ `tenant_complaints_screen`  │ Raise ticket, Category hierarchy,     │
│       │                          │                             │ SLA urgency tracker, Reopen ticket    │
├───────┼──────────────────────────┼─────────────────────────────┼───────────────────────────────────────┤
│ T.4   │ Profile & Community      │ `tenant_more_screen`        │ Signed contract PDF, House rules,     │
│       │                          │                             │ Pre-notify visitors, Exit notice      │
└───────┴──────────────────────────┴─────────────────────────────┴───────────────────────────────────────┘
```

---

### Detailed Wireframes & Component Layouts

#### Screen O.1: Owner Overview (`owner_home_screen.dart`)
```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ [🏢 Cyber City Tower A ▾]                                         [🔔 (2)]  [EN | अ]   │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ OVERVIEW · NOVEMBER 2026                                                               │
│ ┌────────────────────────────────────────────────────────────────────────────────────┐ │
│ │ OCCUPANCY: 95.0% (76 / 80 Beds Occupied)                                           │ │
│ │ • 3 Beds Vacant (Ready to Move)         • 1 Bed Under Notice (Exiting 30 Nov)      │ │
│ └────────────────────────────────────────────────────────────────────────────────────┘ │
│ ┌────────────────────────────────────────────────────────────────────────────────────┐ │
│ │ RENT COLLECTIONS                                                                   │ │
│ │ ₹4,85,000 / ₹6,20,000 (78.2%)           [=== Progress Bar: 78% =========]          │ │
│ │ Outstanding Dues: ₹1,35,000 (14 Tenants)                                           │ │
│ └────────────────────────────────────────────────────────────────────────────────────┘ │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ QUICK OPERATIONAL ACTIONS                                                              │
│ [⚡ 1-Tap Remind All]   [+ Add Tenant]   [+ Record Payment]   [View QR]                │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ PENDING APPROVALS & SLA ALERTS                                                         │
│ • 3 UPI UTR Payments waiting for confirmation                       [Review UTRs →]    │
│ • Room 204: AC Not Cooling · 28 hrs open (SLA Overdue!)             [Assign Plumber →] │
│ • Room 102: November Sub-meter reading pending                      [Notify Caretaker] │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ PENDING RENT TENANTS                                                                   │
│ • Rahul Verma (Room 201-B) · ₹9,500 due (6 days late)               [WhatsApp] [Call]  │
│ • Priya Nair  (Room 304-A) · ₹8,200 due (4 days late)               [WhatsApp] [Call]  │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [🏠 Overview]    [🛏️ Rooms]    [💳 Money (3)]    [🛠️ Ops (2)]    [⚙️ Manage]           │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

#### Screen O.2: Rooms & Bed Inventory (`owner_properties_screen.dart`)
```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ [🏢 Cyber City Tower A ▾]                                         [+ Add Floor / Room] │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ INVENTORY CAPACITY: 76 Occupied · 3 Vacant (Ready) · 1 Under Notice                    │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ ▼ FLOOR 2 (6 Rooms · 14 Beds)                                                          │
│   ┌──────────────────────────────────────────────────────────────────────────────────┐ │
│   │ Room 201 (2-Sharing · Attached Bath · Balcony)                   [⚙️ Room Options]│ │
│   │ Sub-Meter: #SM-201 · Last: 1,580 kWh · ₹10/unit                                  │ │
│   │ [Bed A: Rahul Verma · ₹9,500 (Occupied)]  [Bed B: Aman Gupta · ₹9,500 (Occupied)]│ │
│   └──────────────────────────────────────────────────────────────────────────────────┘ │
│   ┌──────────────────────────────────────────────────────────────────────────────────┐ │
│   │ Room 202 (2-Sharing · Attached Bath)                             [⚙️ Room Options]│ │
│   │ Sub-Meter: #SM-202 · Last: 1,120 kWh · ₹10/unit                                  │ │
│   │ [Bed A: Rohit Sen · ₹9,000 (Under Notice: 30 Nov)]   [Bed B: (Vacant - Ready)]   │ │
│   └──────────────────────────────────────────────────────────────────────────────────┘ │
│ ► FLOOR 3 (6 Rooms · 14 Beds)                                                          │
│ ► FLOOR 4 (6 Rooms · 12 Beds)                                                          │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [🏠 Overview]    [🛏️ Rooms]    [💳 Money (3)]    [🛠️ Ops (2)]    [⚙️ Manage]           │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

#### Screen O.3: Money Command Center (`owner_finance_screen.dart`)
```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ MONEY COMMAND CENTER                                              [+ Record Expense]   │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ [ Collections & Dues ]   [ Sub-Meters ]   [ UTR Approvals (3) ]   [ P&L / Expenses ]   │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ PENDING UPI UTR APPROVALS (3)                                                          │
│ ┌────────────────────────────────────────────────────────────────────────────────────┐ │
│ │ Rahul Verma (Room 201-B) · Cyber City Tower A                                      │ │
│ │ Amount Paid: ₹10,350.00 via GPay                                                   │ │
│ │ UTR Reference: 430982174829 · Paid Today 11:24 AM                                  │ │
│ │ [ View Screenshot ↗ ]                                                              │ │
│ │ [ Reject ]                                         [ Confirm Receipt ✓ ]           │ │
│ └────────────────────────────────────────────────────────────────────────────────────┘ │
│ ┌────────────────────────────────────────────────────────────────────────────────────┐ │
│ │ Ananya Sharma (Room 104-A) · Cyber City Tower A                                    │ │
│ │ Amount Paid: ₹8,500.00 via PhonePe                                                 │ │
│ │ UTR Reference: 430991827361 · Paid Today 10:45 AM                                  │ │
│ │ [ Reject ]                                         [ Confirm Receipt ✓ ]           │ │
│ └────────────────────────────────────────────────────────────────────────────────────┘ │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [🏠 Overview]    [🛏️ Rooms]    [💳 Money (3)]    [🛠️ Ops (2)]    [⚙️ Manage]           │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

#### Screen O.5: Manage & Profile Hub (`profile_screen.dart`)
```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ MANAGE & PROFILE                                                                       │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ [User Avatar]  Vikram Singh                                                            │
│ +91 98112 34567 · Owner (Nivanta Residency, Gurugram)                                  │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ WORKSPACE & PREFERENCES                                                                │
│ 🌐 App Language                       [ English | हिंदी (Devanagari) ]                  │
│ 🛠️ Ground Ops Mode (Caretaker View)   [ Toggle: OFF / ON ]                             │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ WHITE-LABEL & PROPERTY SETUP                                                           │
│ 🏷️ PG Brand Name & Logo               [ Nivanta Residency ]                            │
│ 💳 UPI ID & Payment QR Code           [ vikram@icici · View QR ↗ ]                     │
│ 📅 Default Billing Cycle              [ 1st-to-1st (Pro-Rata) ▾ ]                      │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ STAFF & TEAM ACCESS                                                                    │
│ 👥 Manage Caretakers & Logins         [ 2 Active Caretakers · Add Staff ]              │
│ 🔑 Generate Caretaker Login PIN       [ PIN: 482910 ]                                  │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ POLICIES, SECURITY & SESSION                                                           │
│ 📜 House Rules & Notice Board         [ Edit 12 House Rules ]                          │
│ 🔒 Change Password & Biometric Lock   [ Configured ]                                   │
│ 🚪 Sign Out                           [ Logout Session ]                               │
│ Nivanta Enterprise Operations Platform · v2.2.0+1 (Client: nivanta_pilot)               │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [🏠 Overview]    [🛏️ Rooms]    [💳 Money (3)]    [🛠️ Ops (2)]    [⚙️ Manage]           │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

#### Screen C.2: Sub-Meter Station (`caretaker_meters_screen.dart`)
```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ ⚡ SUB-METER READING STATION · ROOM 204                                                │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ Previous Reading (Locked): 1,420 kWh (Recorded 01 Oct 2026)                            │
│ New Meter Reading: [ 1,580 ] kWh                                                       │
│ Units Consumed: 160 kWh · Rate: ₹10.00/kWh · Total Room Bill: ₹1,600.00                │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ OCCUPANCY SPLIT (THE TENANT SPLIT LAW):                                                │
│ Currently Occupied Beds: 2 Beds (Rahul Verma, Aman Gupta)                              │
│ Per-Bed Share: ₹1,600.00 ÷ 2 = ₹800.00 per tenant                                      │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ PHOTOGRAPHIC EVIDENCE (COMPRESSED TO <180 KB):                                         │
│ ┌────────────────────────────────────────────────────────────────────────────────────┐ │
│ │ [📷 Timestamped Meter Photo Preview]                                               │ │
│ │ "Room 204 · 01 Nov 2026 10:14 AM · Reading: 1580 kWh · Lat: 28.459 · Long: 77.026"│ │
│ └────────────────────────────────────────────────────────────────────────────────────┘ │
│ [ 🔄 Re-take Photo ]                                                                   │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ [ Submit Reading for Owner Approval → ]                                                │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [📋 Tasks]        [⚡ Meters]        [💵 Cash Ledger]        [🛠️ Ground Ops]           │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

#### Screen T.1: Tenant My Stay & Direct UPI Pay (`tenant_home_screen.dart`)
```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│ 🏠 MY STAY · ROOM 204 (BED B) · NIVANTA RESIDENCY                                      │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ CURRENT OUTSTANDING DUES (NOVEMBER 2026)                                               │
│ Total Payable: ₹10,350.00 (Due Date: 07 Nov 2026)                                      │
│ • Base Room Rent: ₹9,500.00                                                            │
│ • Electricity Share (80 kWh @ ₹10): ₹800.00          [View Timestamped Meter Photo ↗]  │
│ • Late Payment Fee: ₹50.00                                                             │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ ZERO-GATEWAY-FEE PAYMENT OPTIONS:                                                      │
│ ┌────────────────────────────────────────────────────────────────────────────────────┐ │
│ │ [ ⚡ PAY DIRECTLY VIA UPI APP (GPAY / PHONEPE / PAYTM) ]                            │ │
│ │ (Zero transaction charge · Direct transfer to Owner's Bank Account)               │ │
│ └────────────────────────────────────────────────────────────────────────────────────┘ │
│ OR Pay via Owner QR Code:                                                              │
│ [ View Owner UPI QR Code ]  ->  [ Submit 12-Digit Bank UTR / Screenshot ]              │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ SECURITY DEPOSIT STATUS: ₹9,500.00 Held Safely by Owner                                │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  [🏠 My Stay]        [🧾 Bills]        [🛠️ Complaints]        [👤 Profile]             │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 7. UI / UX Design Specifications & Token Architecture

### 7.1 The Daylight Enterprise Palette
To resolve the dark-theme muddiness and low-contrast issues identified on the Samsung Galaxy S24, the application adopts the crisp **Daylight Enterprise Palette**:

```
┌─────────────────────────────────┬───────────┬───────────────────────────────────────────┐
│ Token Identifier                │ Hex Code  │ Semantic Usage                            │
├─────────────────────────────────┼───────────┼───────────────────────────────────────────┤
│ `DaylightTokens.canvas`         │ `#F8FAFC` │ Main screen background (Cool Slate 50)    │
│ `DaylightTokens.surface`        │ `#FFFFFF` │ Card and dialog surface (Pure White)      │
│ `DaylightTokens.surfaceBorder`  │ `#E2E8F0` │ Subtle card outline (Slate 200)           │
│ `DaylightTokens.textPrimary`    │ `#0F172A` │ Headers, high-emphasis text (Slate 900)   │
│ `DaylightTokens.textSecondary`  │ `#64748B` │ Labels, hints, timestamps (Slate 500)     │
│ `DaylightTokens.textMuted`      │ `#94A3B8` │ Placeholder text, disabled (Slate 400)    │
│ `DaylightTokens.primary`        │ `#4F46E5` │ Interactive brand accent (Indigo 600)     │
│ `DaylightTokens.primarySubtle`  │ `#EEF2FF` │ Accent chip background (Indigo 50)        │
│ `DaylightTokens.success`        │ `#16A34A` │ Paid status, occupied beds (Green 600)    │
│ `DaylightTokens.warning`        │ `#D97706` │ Pending dues, under notice (Amber 600)    │
│ `DaylightTokens.danger`         │ `#DC2626` │ Overdue rent, critical SLA (Red 600)      │
└─────────────────────────────────┴───────────┴───────────────────────────────────────────┘
```

### 7.2 Strict 4-Tier Typography Hierarchy
Eliminating heavy bold weights (`FontWeight.w800` and `w900`) prevents horizontal text truncation and visual clutter on 1080p mobile viewports:
- **`Body Regular (w400)`**: 13–14px, line-height 1.4. Used for descriptions, subtitles, transaction notes, and form helper text.
- **`Label Medium (w500)`**: 12–13px, line-height 1.2. Used for table headers, tab bars, input labels, and filter chips.
- **`Title SemiBold (w600)`**: 16–18px, line-height 1.3. Used for card headers, screen app bar titles, and section dividers.
- **`Metric Bold (w700)`**: 22–26px, line-height 1.1. Restricted strictly to numeric currency figures and key statistical KPI indicators.

### 7.3 Navigation Architecture & S24 Safe-Zone Compliance
- **Flush Material 3 `NavigationBar`**: Replaces the overflowing floating dock with a system-integrated 5-tab bar adhering to Android 15/17 edge-to-edge gesture navigation bars.
- **Zero Fixed Height Constraints**: All cards and list items use flexible column layouts (`MainAxisSize.min`) with `SingleChildScrollView` to prevent pixel overflows on high-DPI displays.

---

## 8. Non-Functional Requirements (NFRs)

```
┌───────────────────────────────┬─────────────────────────────────────────────────────────┐
│ Requirement Category          │ Acceptance Standard                                     │
├───────────────────────────────┼─────────────────────────────────────────────────────────┤
│ Application Cold Start        │ < 1.4 seconds to interactive screen on Samsung S24      │
│ Frame Rate & Rendering        │ Stable 60 FPS / 120 FPS during list scrolling           │
│ Sub-Meter Photo Compression   │ 5–10 MB raw camera capture compressed to <180 KB within  │
│                               │ 300 ms on device                                        │
│ Memory Footprint              │ Maximum RAM consumption < 140 MB under peak usage       │
│ Offline Resilience            │ Local caching of active property, room roster, and bed  │
│                               │ matrix; offline queue for meter reading drafts          │
│ Security & Data Privacy       │ RLS policies on 100% of tables; private bucket access   │
│                               │ for Aadhaar and KYC storage; zero hardcoded credentials │
│ Localization Latency          │ English ↔ Hindi switch re-renders entire UI in < 80 ms  │
└───────────────────────────────┴─────────────────────────────────────────────────────────┘
```

---

## 9. Implementation Roadmap & Execution Sign-Off

### Phase 1: Core Navigation, Daylight Theme & Profile Screen (Immediate Target)
- [ ] Add production dependencies to `pubspec.yaml`: `flutter_svg`, `pdf`, `printing`, `flutter_image_compress`.
- [ ] Implement `lib/core/theme.dart` with Daylight Enterprise tokens and 4-tier typography.
- [ ] Build `lib/screens/common/profile_screen.dart` with user profile, language toggle, Ground Ops switch, UPI QR settings, staff management, and logout.
- [ ] Refactor `lib/screens/owner/owner_shell.dart` to flush Material 3 5-tab `NavigationBar` (`Overview`, `Rooms`, `Money`, `Ops`, `Manage`).
- [ ] Refactor `owner_home_screen.dart` and `owner_finance_screen.dart` to eliminate bold clutter and text overflows on Galaxy S24.

### Phase 2: Invoicing, Receipts & Sub-Meter Compression
- [ ] Implement on-device PDF rent receipt and invoice generation (`lib/core/pdf_receipt_generator.dart`).
- [ ] Integrate client-side image compression in `caretaker_meters_screen.dart` before upload.
- [ ] Add dynamic UPI QR rendering with pre-filled amount and invoice reference.
- [ ] Add 1-tap WhatsApp bulk payment reminder dispatch on Owner Control Tower.

### Phase 3: Operational & Compliance Extensions
- [ ] Implement on-device State Police Verification Form PDF generator.
- [ ] Add touch-signature rental agreement component.
- [ ] Add SLA countdown timer badges to maintenance tickets.
- [ ] Add Owner cash handover reconciliation action for Caretaker cash-in-hand.

---

## 10. Verification Criteria on Samsung Galaxy S24

This PRD is satisfied when:
1. The Flutter mobile app runs on the attached Samsung Galaxy S24 (`SM S921E`) with zero text overflows, zero horizontal clipping, and zero visual stutter.
2. An owner can switch between English and Hindi in real time with immediate translation of all UI labels.
3. Sub-meter readings upload compressed photographic evidence and split room bills accurately among active tenants.
4. Downloadable vector PDF rent receipts are generated on-device with custom PG white-label branding.
5. All operations strictly preserve the Caretaker-Ally Law and the Tenant Split Law.
