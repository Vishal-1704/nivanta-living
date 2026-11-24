# Nivanta Enterprise Architecture: UI Flow, User Journey, DFD & ERD

> **Scope:** Complete Enterprise Multi-Tenant PG Operations Platform (White-Label Flutter App + Branded PG Web Page + Supabase Backend).  
> **Roles:** `Owner` (Executive + Full Caretaker Ground Ops), `Caretaker`, `Tenant` — all inside one individually white-labeled app per PG business.

---

## 1. Complete UI & Screen Navigation Flow (Owner Registration → Tenant Login)

```mermaid
flowchart TD
    Launch["App Launch (Load BrandConfig + EN/HI Preference)"] --> SessionCheck{"Active Supabase Session?"}

    SessionCheck -- "No" --> AuthScreen["Auth Screen (EN / Hindi Toggle)"]
    AuthScreen --> LoginTab["Login: Mobile Number or Email + Password"]
    AuthScreen --> OwnerSignup["Owner Sign Up: Name, 10-Digit Phone, Optional Email, Password"]
    AuthScreen --> ForgotPass["Forgot Password: Email Reset Link / Owner-Dev Reset"]

    LoginTab --> EdgePhone["Edge Function: auth-phone-login (Phone -> Auth Email)"]
    EdgePhone --> SessionReady["Session Established"]
    OwnerSignup --> SessionReady

    SessionCheck -- "Yes" --> SessionReady
    SessionReady --> LoadProfile["Load Profile + org_memberships + Brand Theme"]
    LoadProfile --> CheckOrg{"Has Active PG Org?"}

    CheckOrg -- "No (New Owner)" --> SetupWizard["Owner Setup Wizard: PG Brand Name, Logo/Color, UPI ID + QR"]
    SetupWizard --> InitProps["Add First Property + Floors/Rooms/Beds (or Sample PG Seed)"]
    InitProps --> OwnerTower

    CheckOrg -- "Yes" --> RoleRouter{"User Role?"}

    RoleRouter -- "Owner" --> OwnerTower["Owner Control Tower"]
    OwnerTower --> OwnerModeSwitch{"Ground Ops Mode?"}
    OwnerModeSwitch -- "Off (Executive)" --> OwnerTabs["Owner 5-Tab Workspace"]
    OwnerModeSwitch -- "On (Caretaker Access)" --> CaretakerTabs

    OwnerTabs --> O1["1. Control Tower: Multi-PG KPIs, Vacancy Loss, SLA Alerts, Audit Logs"]
    OwnerTabs --> O2["2. Properties & CRM: Bed Matrix, Leads/Visits, Bed Holds, Room Transfers"]
    OwnerTabs --> O3["3. Billing & Approvals: Monthly Rent Run, UTR Verify, Meter Publish, Settlements"]
    OwnerTabs --> O4["4. P&L & Payroll: Property P&L, Owner Expenses, Caretaker/Cook Salaries"]
    OwnerTabs --> O5["5. Brand & Team: UPI QR Upload, Caretaker/Tenant Logins, Docs/KYC, Public PG Page"]

    RoleRouter -- "Caretaker" --> CaretakerTabs["Caretaker 4-Tab Workspace"]
    CaretakerTabs --> C1["1. Daily Tasks: Pending Meters, SLA Tickets, Check-ins, Cash-in-Hand"]
    CaretakerTabs --> C2["2. Sub-Meters: Locked Prev Reading, New Reading, Photo Proof, Move-In/Out Snapshot"]
    CaretakerTabs --> C3["3. Cash Ledger: Cash Rent Collected, Expense Receipts, Net Cash-in-Hand"]
    CaretakerTabs --> C4["4. Ground Ops: Check-in, Transfer Request, Checkout Proposal, Visitors, Complaints"]

    RoleRouter -- "Tenant" --> TenantTabs["Tenant 4-Tab Workspace"]
    TenantTabs --> T1["1. My Stay & Dues: Room/Bed, Deposit, Owner UPI QR + Deep-Link, UTR/Partial Pay"]
    TenantTabs --> T2["2. Bills & Proofs: Itemized Rent + Split Meter Photo Proof, Digital Receipts"]
    TenantTabs --> T3["3. Complaints: Raise Ticket + Photo, SLA Tracker, Reopen if Unresolved"]
    TenantTabs --> T4["4. More: Pre-Notify Visitor, Leave Request, Notices, PG Document/KYC Centre, Password"]
```

---

## 2. End-to-End Multi-Role Business Journey (Registration to Checkout Settlement)

```mermaid
sequenceDiagram
    actor Owner as PG Owner
    actor Lead as Prospect / Tenant
    actor Caretaker as Caretaker
    participant App as Nivanta Flutter App
    participant Auth as Supabase Auth & Edge Functions
    participant DB as Postgres (RLS) + Storage

    Note over Owner,DB: Phase 1 - Owner Registration & White-Label Setup
    Owner->>App: Sign Up (Name, Phone, Optional Email, Password)
    App->>Auth: createUser + Profile Trigger
    Owner->>App: Setup Wizard (PG Name, Colors, UPI QR, Property, Rooms/Beds)
    App->>DB: bootstrap_owner_org() + Upload UPI QR to private Storage
    Owner->>App: Invite Caretaker (Phone + Initial PIN + Assigned Property)
    App->>Auth: manage-member Edge Function (Owner stays logged in)

    Note over Owner,DB: Phase 2 - Lead CRM, Visit & Tenant Onboarding
    Lead->>App: Enquiry from Branded PG Website / Walk-in
    Caretaker->>DB: Log Lead -> Schedule Visit -> Bed Token Hold (with expiry)
    Caretaker->>App: Check-In Tenant (Rent, Deposit, 1st-to-1st or Join-Date, Grace Days)
    App->>Auth: manage-member creates Tenant Login (Phone + PIN + Optional Email)
    App->>DB: Create Tenancy + Mark Bed Occupied + Upload KYC & Agreement + First Invoice

    Note over Owner,DB: Phase 3 - Monthly Billing, Sub-Meter Split & UPI/Cash Collection
    Owner->>DB: Trigger Monthly Rent Run (generates dues + marks overdue past grace days)
    Caretaker->>App: Capture Room Sub-Meter Reading + Photo Proof
    App->>DB: Save Draft Reading (units * rate / occupied_count)
    Owner->>App: Review Photo & Publish Meter Bill
    App->>DB: publish_meter_reading() updates Room Reading + Tenant Invoices
    Lead->>App: Tenant logs in -> Views Rent + Split Elec + Meter Photo + Owner UPI QR
    Lead->>App: Pays directly via UPI App -> Submits 12-digit UTR (+ optional screenshot)
    Owner->>App: Checks bank -> Taps Confirm Receipt
    App->>DB: verify_payment() -> Status Paid + Digital Receipt + wa.me Share Card

    Note over Owner,DB: Phase 4 - Cash Custody, Room Transfer & Deposit Settlement
    Caretaker->>DB: Record Cash Rent Collected & Authorised Expense Receipts
    Owner->>DB: Confirm Cash Handover Received
    Caretaker->>DB: Propose Checkout (Final Meter Snapshot + Deductions + Evidence Photos)
    Owner->>DB: finalize_deposit_settlement() -> Net Refund Issued -> Bed Marked Vacant
```

---

## 3. Data Flow Diagrams (DFD Level 0 & Level 1)

### DFD Level 0 — System Context Diagram

```mermaid
flowchart LR
    Owner["External Entity: PG Owner"]
    Caretaker["External Entity: Caretaker"]
    Tenant["External Entity: Tenant"]
    Prospect["External Entity: PG Prospect / Lead"]
    DevAdmin["External Entity: Developer Admin CLI"]

    System["0.0 Nivanta Multi-Tenant PG Operations Platform"]

    UPI["External: Owner Bank / UPI Apps"]
    EmailSys["External: Email SMTP (Password Reset)"]
    WhatsApp["External: WhatsApp (wa.me Bill & Receipt Links)"]

    Owner -- "Org Setup, Rules, Approvals, Payroll, Branding" --> System
    System -- "Multi-PG KPIs, Exceptions, P&L, Audit Trail" --> Owner

    Caretaker -- "Meter Photos, Cash/Expense Receipts, Check-in/Out, Visitors" --> System
    System -- "Daily Tasks, Assigned Property Ops" --> Caretaker

    Tenant -- "UTR Proofs, Complaints, Leave, Visitor Pre-Entry, KYC Docs" --> System
    System -- "Itemized Bills, Meter Photos, Receipts, Notices" --> Tenant

    Prospect -- "Room Enquiry / Visit Request" --> System
    System -- "Branded PG Storefront & Availability" --> Prospect

    DevAdmin -- "Service Role Admin Password/Email Override" --> System

    System -- "UPI QR / Deep-Link Payment Request" --> UPI
    System -- "Reset Password Email" --> EmailSys
    System -- "Pre-filled Rent/Receipt Share" --> WhatsApp
```

### DFD Level 1 — Internal Processes & Data Stores

```mermaid
flowchart LR
    Owner(["PG Owner"])
    Caretaker(["Caretaker"])
    Tenant(["Tenant"])
    Dev(["Developer CLI"])

    P1["1.0 Auth, White-Label & Access Control"]
    P2["2.0 Lead CRM, Property & Tenancy Lifecycle"]
    P3["3.0 Metering, Rent Billing, UPI & Cash Ledger"]
    P4["4.0 Complaints, Visitors, Docs & Audit"]

    D1[("D1: Auth, Profiles & Org Memberships")]
    D2[("D2: Organizations, Properties, Rooms & Beds")]
    D3[("D3: Leads, Tenancies & Transfers")]
    D4[("D4: Meters, Invoices, Payments, Cash & Settlements")]
    D5[("D5: Complaints, Visitors, Leaves, Notices & Audit")]
    D6[("D6: Private Storage Bucket pg-evidence")]

    Owner --> P1
    Caretaker --> P1
    Tenant --> P1
    Dev --> P1
    P1 <--> D1
    P1 <--> D2

    Owner --> P2
    Caretaker --> P2
    P2 <--> D2
    P2 <--> D3

    Caretaker --> P3
    Tenant --> P3
    Owner --> P3
    P3 <--> D3
    P3 <--> D4
    P3 --> D6

    Tenant --> P4
    Caretaker --> P4
    Owner --> P4
    P4 <--> D5
    P4 <--> D6
```

---

## 4. Complete Enterprise Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    ORGANIZATIONS ||--o{ ORG_MEMBERSHIPS : "has members"
    ORGANIZATIONS ||--o{ PROPERTIES : "owns"
    ORGANIZATIONS ||--o{ AUDIT_LOGS : "tracks"
    PROFILES ||--o{ ORG_MEMBERSHIPS : "belongs to"
    PROPERTIES ||--o{ ROOMS : "contains"
    PROPERTIES ||--o{ LEADS : "receives"
    PROPERTIES ||--o{ STAFF_EXPENSES : "incurs"
    PROPERTIES ||--o{ CASH_LEDGER : "tracks"
    PROPERTIES ||--o{ NOTICES : "publishes"
    ROOMS ||--o{ BEDS : "has"
    ROOMS ||--o{ METER_READINGS : "records"
    BEDS ||--o{ LEADS : "token hold"
    BEDS ||--o{ TENANCIES : "assigned to"
    TENANCIES ||--o{ INVOICES : "billed via"
    TENANCIES ||--o{ ROOM_TRANSFERS : "requests"
    TENANCIES ||--o{ SETTLEMENTS : "closes with"
    TENANCIES ||--o{ LEAVE_REQUESTS : "submits"
    TENANCIES ||--o{ COMPLAINTS : "raises"
    TENANCIES ||--o{ DOCUMENTS : "stores"
    METER_READINGS ||--o{ INVOICES : "splits electricity to"
    INVOICES ||--o{ PAYMENTS : "paid by"
    ROOMS ||--o{ VISITORS : "hosts"

    ORGANIZATIONS {
        uuid id PK
        text slug UK
        text name
        text primary_color
        text accent_color
        text owner_upi_id
        text owner_upi_qr_url
        int default_notice_days
        int default_deposit_months
    }

    PROFILES {
        uuid user_id PK
        text full_name
        text phone UK
        text recovery_email
        text preferred_lang
    }

    ORG_MEMBERSHIPS {
        uuid id PK
        uuid org_id FK
        uuid user_id FK
        text role
        uuid assigned_property_id FK
        boolean is_active
    }

    PROPERTIES {
        uuid id PK
        uuid org_id FK
        text name
        text city
        text address
        numeric electricity_rate
        int complaint_sla_hours
        boolean visitor_room_allowed
    }

    ROOMS {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        int floor_no
        text room_no
        int sharing_type
        numeric default_rent
        numeric last_meter_reading
    }

    BEDS {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid room_id FK
        text bed_label
        text status
    }

    LEADS {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid held_bed_id FK
        text name
        text phone
        text source
        text stage
        timestamptz visit_at
        numeric token_amount
        timestamptz hold_expires_at
    }

    TENANCIES {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid room_id FK
        uuid bed_id FK
        uuid tenant_user_id FK
        text tenant_name
        text tenant_phone
        numeric monthly_rent
        numeric security_deposit
        text billing_cycle
        int grace_days
        date join_date
        date move_out_date
        text status
    }

    ROOM_TRANSFERS {
        uuid id PK
        uuid org_id FK
        uuid tenancy_id FK
        uuid from_bed_id FK
        uuid to_bed_id FK
        numeric new_monthly_rent
        numeric meter_snapshot
        text status
        uuid requested_by FK
        uuid approved_by FK
    }

    METER_READINGS {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid room_id FK
        numeric previous_reading
        numeric current_reading
        numeric units
        numeric rate_per_unit
        numeric total_amount
        int occupied_count
        numeric per_tenant_share
        text photo_url
        text reading_type
        text status
        text billing_month
    }

    INVOICES {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid tenancy_id FK
        uuid meter_reading_id FK
        text billing_month
        numeric rent_amount
        numeric electricity_amount
        numeric late_fee
        numeric total_amount
        numeric paid_amount
        date due_date
        text status
    }

    PAYMENTS {
        uuid id PK
        uuid org_id FK
        uuid invoice_id FK
        uuid tenancy_id FK
        numeric amount
        text mode
        text utr_number
        text proof_url
        text receipt_no
        text status
        uuid verified_by FK
    }

    CASH_LEDGER {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid caretaker_user_id FK
        text entry_type
        text category
        numeric amount
        text receipt_url
        text handover_status
    }

    STAFF_EXPENSES {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        text category
        text staff_name
        numeric amount
        text expense_month
        text receipt_url
        uuid recorded_by FK
    }

    SETTLEMENTS {
        uuid id PK
        uuid org_id FK
        uuid tenancy_id FK
        numeric deposit_held
        numeric final_rent_due
        numeric final_electricity_due
        numeric deductions
        text deduction_reason
        text evidence_url
        numeric net_refund
        text refund_utr
        text status
    }

    COMPLAINTS {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid room_id FK
        uuid tenancy_id FK
        text category
        text priority
        text description
        text photo_url
        text status
        timestamptz sla_deadline
    }

    VISITORS {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid room_id FK
        text visitor_name
        text visitor_phone
        text purpose
        timestamptz expected_at
        text status
    }

    LEAVE_REQUESTS {
        uuid id PK
        uuid org_id FK
        uuid tenancy_id FK
        date from_date
        date to_date
        text reason
        text status
    }

    NOTICES {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        text title
        text body
        text category
    }

    DOCUMENTS {
        uuid id PK
        uuid org_id FK
        uuid property_id FK
        uuid tenancy_id FK
        text title
        text doc_type
        text file_url
    }

    AUDIT_LOGS {
        uuid id PK
        uuid org_id FK
        uuid actor_user_id FK
        text action
        text entity_type
        uuid entity_id
        jsonb details
    }
```

---

## 5. Key Architectural Rules Enforced Across All Flows

1. **Zero-SMS-OTP Free Auth:** Users log in with **10-digit Mobile Number OR Email + Password**. Owners create Caretaker/Tenant logins via `manage-member` without losing their session; users who add an email can reset via email; you as developer can override any password via [admin_auth.py](file:///d:/pg/tools/admin_auth.py).
2. **Owner = Executive + Ground Ops:** Owner sees multi-property control tower, approvals, payroll/P&L, and audit logs, **plus** can flip `Ground Ops Mode` on to execute every Caretaker workflow directly.
3. **Electricity Split Law:** `Room Bill ÷ Current Occupied Count` (1 occupant in a 2-sharing room = 100%). Mid-month move-in/move-out captures a meter snapshot so segments split fairly.
4. **Two-Step Zero-MDR Payment:** Tenant pays Owner's UPI QR directly and submits UTR → Owner confirms bank credit → Verified Digital Receipt + optional `wa.me` share.
5. **Strict Multi-Tenant Isolation:** Every table enforces `org_id` RLS; Caretakers are scoped to `assigned_property_id`; Tenants only see their own tenancy, room meter proofs, and property notices; `pg-evidence` uses private signed URLs.
