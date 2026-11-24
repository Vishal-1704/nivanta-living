enum AppLang { en, hi }

class L10n {
  static const Map<String, Map<AppLang, String>> _strings = {
    'app_tagline': {
      AppLang.en: 'Multi-Property PG Operations',
      AppLang.hi: 'मल्टी-प्रॉपर्टी पीजी प्रबंधन',
    },
    'sign_in': {AppLang.en: 'Sign In', AppLang.hi: 'लॉग इन करें'},
    'create_owner_account': {AppLang.en: 'Owner Sign Up', AppLang.hi: 'मालिक पंजीकरण'},
    'phone_or_email': {AppLang.en: 'Mobile Number or Email', AppLang.hi: 'मोबाइल नंबर या ईमेल'},
    'password': {AppLang.en: 'Password / PIN', AppLang.hi: 'पासवर्ड / पिन'},
    'full_name': {AppLang.en: 'Full Name', AppLang.hi: 'पूरा नाम'},
    'phone_10': {AppLang.en: '10-Digit Mobile Number', AppLang.hi: '10 अंकों का मोबाइल नंबर'},
    'email_optional': {AppLang.en: 'Email (Optional, for Password Reset)', AppLang.hi: 'ईमेल (वैकल्पिक, पासवर्ड रीसेट हेतु)'},
    'forgot_password': {AppLang.en: 'Forgot Password (Email)?', AppLang.hi: 'पासवर्ड भूल गए (ईमेल)?'},
    'send_reset_link': {AppLang.en: 'Send Reset Link', AppLang.hi: 'रीसेट लिंक भेजें'},
    'reset_sent': {
      AppLang.en: 'If this email is registered, a password reset link has been sent.',
      AppLang.hi: 'यदि यह ईमेल पंजीकृत है, तो पासवर्ड रीसेट लिंक भेज दिया गया है।',
    },
    'logout': {AppLang.en: 'Logout', AppLang.hi: 'लॉग आउट'},
    'cancel': {AppLang.en: 'Cancel', AppLang.hi: 'रद्द करें'},
    'setup_title': {AppLang.en: 'Set Up Your PG Business', AppLang.hi: 'अपना पीजी व्यवसाय सेट करें'},
    'pg_brand_name': {AppLang.en: 'PG Brand Name', AppLang.hi: 'पीजी ब्रांड का नाम'},
    'owner_upi_id': {AppLang.en: 'Owner UPI ID (Optional)', AppLang.hi: 'मालिक की यूपीआई आईडी (वैकल्पिक)'},
    'load_sample_pg': {
      AppLang.en: 'Pre-load 2 Sample Properties to Test Instantly',
      AppLang.hi: 'तुरंत परीक्षण के लिए 2 Sample प्रॉपर्टी लोड करें',
    },
    'create_workspace': {AppLang.en: 'Create PG Workspace', AppLang.hi: 'पीजी कार्यक्षेत्र बनाएँ'},

    // Navigation & Roles
    'owner_mode': {AppLang.en: 'Owner Control Tower', AppLang.hi: 'मालिक नियंत्रण केंद्र'},
    'ground_ops_mode': {AppLang.en: 'Caretaker Ground Ops', AppLang.hi: 'केयरटेकर कार्य मोड'},
    'switch_to_ground_ops': {AppLang.en: 'Ground Ops', AppLang.hi: 'ग्राउंड ऑप्स'},
    'back_to_owner': {AppLang.en: 'Owner Tower', AppLang.hi: 'मालिक डैशबोर्ड'},

    // Owner Tabs
    'tab_overview': {AppLang.en: 'Overview', AppLang.hi: 'डैशबोर्ड'},
    'tab_rooms': {AppLang.en: 'Rooms', AppLang.hi: 'कमरे'},
    'tab_properties': {AppLang.en: 'Rooms', AppLang.hi: 'कमरे'},
    'tab_money': {AppLang.en: 'Money', AppLang.hi: 'पेमेंट्स'},
    'tab_approvals': {AppLang.en: 'Approvals', AppLang.hi: 'स्वीकृति'},
    'tab_finance': {AppLang.en: 'Finance & P&L', AppLang.hi: 'वित्त व आय-व्यय'},
    'tab_ops': {AppLang.en: 'Operations', AppLang.hi: 'ग्राउंड ऑप्स'},
    'tab_manage': {AppLang.en: 'Manage', AppLang.hi: 'सेटिंग्स'},

    'occupancy_status': {AppLang.en: 'Occupancy Status', AppLang.hi: 'ऑक्यूपेंसी स्थिति'},
    'ready_beds': {AppLang.en: 'Ready Beds', AppLang.hi: 'खाली तैयार बेड'},
    'under_notice_beds': {AppLang.en: 'Under Notice', AppLang.hi: 'नोटिस पर'},
    'manage_title': {AppLang.en: 'Manage & Profile Hub', AppLang.hi: 'प्रबंधन व प्रोफ़ाइल'},
    'app_language': {AppLang.en: 'App Language', AppLang.hi: 'ऐप भाषा'},
    'english': {AppLang.en: 'English', AppLang.hi: 'English'},
    'hindi': {AppLang.en: 'हिंदी (Devanagari)', AppLang.hi: 'हिंदी (Devanagari)'},
    'ground_ops_toggle': {AppLang.en: 'Ground Ops Mode (Caretaker View)', AppLang.hi: 'ग्राउंड ऑप्स मोड (केयरटेकर व्यू)'},
    'ground_ops_subtitle': {AppLang.en: 'Access ground operations, meters & cash tasks', AppLang.hi: 'मीटर रीडिंग, चेक-इन व कैश लेजर एक्सेस करें'},
    'team_and_staff': {AppLang.en: 'Staff & Team Logins', AppLang.hi: 'स्टाफ व टीम लॉगिन'},
    'staff_subtitle': {AppLang.en: 'Manage caretakers, assigned buildings & access PINs', AppLang.hi: 'केयरटेकर, बिल्डिंग आवंटन व एक्सेस पिन प्रबंधित करें'},
    'qr_and_upi_setup': {AppLang.en: 'UPI ID & Payment QR Code', AppLang.hi: 'UPI आईडी व पेमेंट QR कोड'},
    'qr_subtitle': {AppLang.en: 'Direct settlement to owner bank account', AppLang.hi: 'मालिक के बैंक खाते में सीधा पेमेंट सेटलमेंट'},
    'billing_cycle_settings': {AppLang.en: 'Default Billing Cycle Rule', AppLang.hi: 'डिफ़ॉल्ट बिलिंग चक्र नियम'},
    'billing_cycle_subtitle': {AppLang.en: '1st-to-1st (Pro-rata) or Join-Date', AppLang.hi: '1 से 1 (प्रो-राटा) या जॉइनिंग तारीख'},
    'app_version': {AppLang.en: 'App Version', AppLang.hi: 'ऐप संस्करण'},

    // Caretaker Tabs
    'tab_tasks': {AppLang.en: 'Daily Tasks', AppLang.hi: 'दैनिक कार्य'},
    'tab_meters': {AppLang.en: 'Sub-Meters', AppLang.hi: 'सब-मीटर'},
    'tab_cash': {AppLang.en: 'Cash Ledger', AppLang.hi: 'कैश खाता'},
    'tab_caretaker_ops': {AppLang.en: 'Ops & Visitors', AppLang.hi: 'संचालन व आगंतुक'},

    // Tenant Tabs
    'tab_stay': {AppLang.en: 'Living Pass', AppLang.hi: 'लिविंग पास'},
    'tab_bills': {AppLang.en: 'Bills & Proof', AppLang.hi: 'बिल और प्रमाण'},
    'tab_complaints': {AppLang.en: 'Complaints', AppLang.hi: 'शिकायतें'},
    'tab_more': {AppLang.en: 'Docs & Leave', AppLang.hi: 'दस्तावेज़ व छुट्टी'},

    // Metrics & Labels
    'total_beds': {AppLang.en: 'Total Beds', AppLang.hi: 'कुल बेड'},
    'occupied': {AppLang.en: 'Occupied', AppLang.hi: 'भरे हुए'},
    'vacant': {AppLang.en: 'Vacant', AppLang.hi: 'खाली'},
    'due': {AppLang.en: 'Due', AppLang.hi: 'बकाया'},
    'paid': {AppLang.en: 'Paid', AppLang.hi: 'भुगतान पूर्ण'},
    'pending_verify': {AppLang.en: 'Pending Verification', AppLang.hi: 'सत्यापन लंबित'},
    'rent_collected': {AppLang.en: 'Collected This Cycle', AppLang.hi: 'इस माह प्राप्त राशि'},
    'rent_pending': {AppLang.en: 'Rent Pending', AppLang.hi: 'बकाया किराया'},
    'cash_in_hand': {AppLang.en: 'Caretaker Cash-in-Hand', AppLang.hi: 'केयरटेकर के पास नकद'},
    'exceptions': {AppLang.en: 'Actionable Exceptions', AppLang.hi: 'तत्काल ध्यान देने योग्य'},
    'all_properties': {AppLang.en: 'All Properties', AppLang.hi: 'सभी प्रॉपर्टी'},
    'add_property': {AppLang.en: 'Add Property', AppLang.hi: 'प्रॉपर्टी जोड़ें'},
    'add_room': {AppLang.en: 'Add Room', AppLang.hi: 'कमरा जोड़ें'},
    'checkin_tenant': {AppLang.en: 'Check-In Tenant', AppLang.hi: 'नया किरायेदार जोड़ें'},
    'billing_cycle': {AppLang.en: 'Billing Cycle', AppLang.hi: 'बिलिंग चक्र'},
    'cycle_first': {AppLang.en: '1st to 1st (Monthly)', AppLang.hi: '1 से 1 तारीख (मासिक)'},
    'cycle_join': {AppLang.en: 'Joining Date to Date', AppLang.hi: 'जॉइनिंग तारीख से तारीख'},
    'monthly_rent': {AppLang.en: 'Monthly Rent (₹)', AppLang.hi: 'मासिक किराया (₹)'},
    'security_deposit': {AppLang.en: 'Security Deposit (₹)', AppLang.hi: 'सिक्योरिटी जमा (₹)'},

    // Electricity & Sub-Meter
    'previous_reading': {AppLang.en: 'Previous Locked Reading', AppLang.hi: 'पिछली लॉक रीडिंग'},
    'current_reading': {AppLang.en: 'New Meter Reading', AppLang.hi: 'नई मीटर रीडिंग'},
    'units_consumed': {AppLang.en: 'Units Consumed', AppLang.hi: 'खपत यूनिट'},
    'occupied_split': {AppLang.en: 'Split Among Occupied Beds', AppLang.hi: 'भरे हुए बेड में विभाजन'},
    'attach_meter_photo': {AppLang.en: 'Attach Meter Photo Proof', AppLang.hi: 'मीटर फोटो प्रमाण जोड़ें'},
    'photo_attached': {AppLang.en: 'Photo Attached ✓', AppLang.hi: 'फोटो संलग्न ✓'},
    'submit_for_owner': {AppLang.en: 'Submit for Owner Publish', AppLang.hi: 'मालिक की स्वीकृति हेतु भेजें'},
    'publish_bill': {AppLang.en: 'Publish Bill to Tenants', AppLang.hi: 'किरायेदारों को बिल भेजें'},

    // Payments & UTR
    'utr_queue': {AppLang.en: 'UPI UTR Queue', AppLang.hi: 'यूपीआई यूटीआर कतार'},
    'meter_queue': {AppLang.en: 'Meter Bills', AppLang.hi: 'मीटर बिल'},
    'cash_handover': {AppLang.en: 'Cash & Settlements', AppLang.hi: 'नकद व निपटान'},
    'confirm_receipt': {AppLang.en: 'Verify & Issue Receipt', AppLang.hi: 'पुष्टि करें व रसीद दें'},
    'flag_issue': {AppLang.en: 'Flag', AppLang.hi: 'चिह्नित करें'},
    'pay_upi_utr': {AppLang.en: 'Pay via Owner UPI & Submit UTR', AppLang.hi: 'यूपीआई से भुगतान करें और यूटीआर दर्ज करें'},
    'utr_12_digit': {AppLang.en: '12-Digit UPI UTR / Ref Number', AppLang.hi: '12 अंकों का यूपीआई यूटीआर नंबर'},
    'submit_utr': {AppLang.en: 'Submit Payment Proof', AppLang.hi: 'भुगतान प्रमाण भेजें'},
    'run_monthly_rent': {AppLang.en: 'Run Monthly Rent Billing', AppLang.hi: 'मासिक किराया बिल जारी करें'},
    'share_whatsapp': {AppLang.en: 'Share on WhatsApp', AppLang.hi: 'व्हाट्सएप पर भेजें'},

    // Cash Ledger & Payroll
    'log_cash_rent': {AppLang.en: 'Record Cash Rent', AppLang.hi: 'नकद किराया दर्ज करें'},
    'log_expense': {AppLang.en: 'Record Expense', AppLang.hi: 'खर्च दर्ज करें'},
    'mark_handover_received': {AppLang.en: 'Mark Handover Received', AppLang.hi: 'नकद प्राप्ति दर्ज करें'},
    'staff_payroll': {AppLang.en: 'Staff Salaries & Owner Expenses', AppLang.hi: 'स्टाफ वेतन व मालिक खर्च'},
    'add_staff_expense': {AppLang.en: 'Log Salary / Building Expense', AppLang.hi: 'वेतन / बिल्डिंग खर्च जोड़ें'},

    // Leads, Transfers, Settlements, Leave
    'leads_crm': {AppLang.en: 'Leads, Visits & Bed Holds', AppLang.hi: 'लीड, विज़िट व बेड होल्ड'},
    'add_lead': {AppLang.en: 'Add Enquiry / Lead', AppLang.hi: 'नई पूछताछ / लीड जोड़ें'},
    'room_transfer': {AppLang.en: 'Room / Bed Transfer', AppLang.hi: 'कमरा / बेड स्थानांतरण'},
    'deposit_settlement': {AppLang.en: 'Deposit Settlement & Refund', AppLang.hi: 'सिक्योरिटी निपटान व रिफंड'},
    'leave_request': {AppLang.en: 'Leave / Absence Notice', AppLang.hi: 'छुट्टी / अनुपस्थिति सूचना'},
    'upload_document': {AppLang.en: 'Upload Agreement / KYC Doc', AppLang.hi: 'एग्रीमेंट / केवाईसी अपलोड करें'},
    'audit_trail': {AppLang.en: 'Audit Trail', AppLang.hi: 'ऑडिट लॉग'},
    'public_pg_page': {AppLang.en: 'Branded PG Public Page Preview', AppLang.hi: 'ब्रांडेड पीजी वेबसाइट प्रीव्यू'},
    'change_password': {AppLang.en: 'Change Password / PIN', AppLang.hi: 'पासवर्ड / पिन बदलें'},
    'upload_upi_qr': {AppLang.en: 'Upload Owner UPI QR Image', AppLang.hi: 'मालिक यूपीआई क्यूआर अपलोड करें'},

    // Complaints, Visitors, Docs
    'raise_complaint': {AppLang.en: 'Raise Complaint', AppLang.hi: 'शिकायत दर्ज करें'},
    'reopen_complaint': {AppLang.en: 'Reopen', AppLang.hi: 'पुनः खोलें'},
    'mark_in_progress': {AppLang.en: 'In Progress', AppLang.hi: 'प्रगति पर'},
    'mark_resolved': {AppLang.en: 'Mark Resolved', AppLang.hi: 'समाधान पूर्ण'},
    'visitor_register': {AppLang.en: 'Visitor Register', AppLang.hi: 'आगंतुक रजिस्टर'},
    'pre_notify_visitor': {AppLang.en: 'Pre-Notify Visitor', AppLang.hi: 'आगंतुक की पूर्व सूचना दें'},
    'document_centre': {AppLang.en: 'PG Document & KYC Centre', AppLang.hi: 'पीजी दस्तावेज़ व केवाईसी केंद्र'},
    'notices': {AppLang.en: 'Notices & Rules', AppLang.hi: 'सूचनाएं और नियम'},

    // Account & White-Label
    'invite_member': {AppLang.en: 'Add Caretaker / Reset Passwords', AppLang.hi: 'केयरटेकर जोड़ें / पासवर्ड बदलें'},
    'update_email': {AppLang.en: 'Recovery Email for Password Reset', AppLang.hi: 'पासवर्ड रीसेट हेतु ईमेल अपडेट करें'},
    'white_label_branding': {AppLang.en: 'White-Label Brand & UPI Settings', AppLang.hi: 'व्हाइट-लेबल ब्रांड और UPI सेटिंग'},
    'save_changes': {AppLang.en: 'Save Changes', AppLang.hi: 'बदलाव सहेजें'},
    'refresh': {AppLang.en: 'Refresh', AppLang.hi: 'रीफ्रेश'},
  };

  static String tr(String key, AppLang lang) {
    return _strings[key]?[lang] ?? _strings[key]?[AppLang.en] ?? key;
  }

  static List<String> get allKeys => _strings.keys.toList();

  static bool hasBothLanguages(String key) {
    final entry = _strings[key];
    return entry != null &&
        (entry[AppLang.en]?.isNotEmpty ?? false) &&
        (entry[AppLang.hi]?.isNotEmpty ?? false);
  }
}
