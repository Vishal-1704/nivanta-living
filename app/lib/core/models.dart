class PgOrganization {
  final String id;
  final String slug;
  final String name;
  final String primaryColor;
  final String accentColor;
  final String ownerUpiId;
  final String ownerUpiQrUrl;
  final int defaultNoticeDays;
  final int defaultDepositMonths;

  const PgOrganization({
    required this.id,
    required this.slug,
    required this.name,
    required this.primaryColor,
    required this.accentColor,
    required this.ownerUpiId,
    required this.ownerUpiQrUrl,
    required this.defaultNoticeDays,
    required this.defaultDepositMonths,
  });

  factory PgOrganization.fromMap(Map<String, dynamic> m) => PgOrganization(
        id: m['id'] as String,
        slug: (m['slug'] ?? '') as String,
        name: (m['name'] ?? 'PG Operations') as String,
        primaryColor: (m['primary_color'] ?? '#F97316') as String,
        accentColor: (m['accent_color'] ?? '#059669') as String,
        ownerUpiId: (m['owner_upi_id'] ?? '') as String,
        ownerUpiQrUrl: (m['owner_upi_qr_url'] ?? '') as String,
        defaultNoticeDays: (m['default_notice_days'] ?? 30) as int,
        defaultDepositMonths: (m['default_deposit_months'] ?? 1) as int,
      );
}

class PgProperty {
  final String id;
  final String orgId;
  final String name;
  final String city;
  final String address;
  final double electricityRate;
  final int defaultGraceDays;
  final int defaultNoticeDays;
  final String caretakerPhone;
  final bool autoPublishMeters;
  final int complaintSlaHours;
  final bool visitorRoomAllowed;

  const PgProperty({
    required this.id,
    required this.orgId,
    required this.name,
    required this.city,
    required this.address,
    required this.electricityRate,
    this.defaultGraceDays = 7,
    this.defaultNoticeDays = 30,
    this.caretakerPhone = '',
    this.autoPublishMeters = false,
    required this.complaintSlaHours,
    required this.visitorRoomAllowed,
  });

  factory PgProperty.fromMap(Map<String, dynamic> m) => PgProperty(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        name: (m['name'] ?? '') as String,
        city: (m['city'] ?? '') as String,
        address: (m['address'] ?? '') as String,
        electricityRate: ((m['electricity_rate'] ?? 10) as num).toDouble(),
        defaultGraceDays: (m['default_grace_days'] ?? 7) as int,
        defaultNoticeDays: (m['default_notice_days'] ?? 30) as int,
        caretakerPhone: (m['caretaker_phone'] ?? '') as String,
        autoPublishMeters: (m['auto_publish_meters'] ?? false) as bool,
        complaintSlaHours: (m['complaint_sla_hours'] ?? 24) as int,
        visitorRoomAllowed: (m['visitor_room_allowed'] ?? true) as bool,
      );
}

class PgRoom {
  final String id;
  final String orgId;
  final String propertyId;
  final int floorNo;
  final String roomNo;
  final int sharingType;
  final double defaultRent;
  final double lastMeterReading;

  const PgRoom({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.floorNo,
    required this.roomNo,
    required this.sharingType,
    required this.defaultRent,
    required this.lastMeterReading,
  });

  factory PgRoom.fromMap(Map<String, dynamic> m) => PgRoom(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        floorNo: (m['floor_no'] ?? 1) as int,
        roomNo: (m['room_no'] ?? '') as String,
        sharingType: (m['sharing_type'] ?? 2) as int,
        defaultRent: ((m['default_rent'] ?? 8000) as num).toDouble(),
        lastMeterReading: ((m['last_meter_reading'] ?? 0) as num).toDouble(),
      );
}

class PgBed {
  final String id;
  final String orgId;
  final String propertyId;
  final String roomId;
  final String bedLabel;
  final String status;

  const PgBed({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.roomId,
    required this.bedLabel,
    required this.status,
  });

  factory PgBed.fromMap(Map<String, dynamic> m) => PgBed(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        roomId: m['room_id'] as String,
        bedLabel: (m['bed_label'] ?? 'A') as String,
        status: (m['status'] ?? 'vacant') as String,
      );
}

class PgTenancy {
  final String id;
  final String orgId;
  final String propertyId;
  final String roomId;
  final String bedId;
  final String? tenantUserId;
  final String tenantName;
  final String tenantPhone;
  final double monthlyRent;
  final double securityDeposit;
  final String billingCycle;
  final int graceDays;
  final DateTime joinDate;
  final double proposedDeduction;
  final String deductionReason;
  final String deductionPhotoUrl;
  final String status;

  const PgTenancy({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.roomId,
    required this.bedId,
    required this.tenantUserId,
    required this.tenantName,
    required this.tenantPhone,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.billingCycle,
    required this.graceDays,
    required this.joinDate,
    required this.proposedDeduction,
    required this.deductionReason,
    required this.deductionPhotoUrl,
    required this.status,
  });

  factory PgTenancy.fromMap(Map<String, dynamic> m) => PgTenancy(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        roomId: m['room_id'] as String,
        bedId: m['bed_id'] as String,
        tenantUserId: m['tenant_user_id'] as String?,
        tenantName: (m['tenant_name'] ?? '') as String,
        tenantPhone: (m['tenant_phone'] ?? '') as String,
        monthlyRent: ((m['monthly_rent'] ?? 0) as num).toDouble(),
        securityDeposit: ((m['security_deposit'] ?? 0) as num).toDouble(),
        billingCycle: (m['billing_cycle'] ?? 'first_to_first') as String,
        graceDays: (m['grace_days'] ?? 7) as int,
        joinDate: DateTime.tryParse((m['join_date'] ?? '').toString()) ?? DateTime.now(),
        proposedDeduction: ((m['proposed_deduction'] ?? 0) as num).toDouble(),
        deductionReason: (m['deduction_reason'] ?? '') as String,
        deductionPhotoUrl: (m['deduction_photo_url'] ?? '') as String,
        status: (m['status'] ?? 'active') as String,
      );
}

class PgMeterReading {
  final String id;
  final String orgId;
  final String propertyId;
  final String roomId;
  final double previousReading;
  final double currentReading;
  final double units;
  final double ratePerUnit;
  final double totalAmount;
  final int occupiedCount;
  final double perTenantShare;
  final String photoUrl;
  final String readingType;
  final String status;
  final String billingMonth;
  final DateTime? autoPublishAt;
  final DateTime createdAt;

  const PgMeterReading({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.roomId,
    required this.previousReading,
    required this.currentReading,
    required this.units,
    required this.ratePerUnit,
    required this.totalAmount,
    required this.occupiedCount,
    required this.perTenantShare,
    required this.photoUrl,
    required this.readingType,
    required this.status,
    required this.billingMonth,
    this.autoPublishAt,
    required this.createdAt,
  });

  factory PgMeterReading.fromMap(Map<String, dynamic> m) => PgMeterReading(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        roomId: m['room_id'] as String,
        previousReading: ((m['previous_reading'] ?? 0) as num).toDouble(),
        currentReading: ((m['current_reading'] ?? 0) as num).toDouble(),
        units: ((m['units'] ?? 0) as num).toDouble(),
        ratePerUnit: ((m['rate_per_unit'] ?? 10) as num).toDouble(),
        totalAmount: ((m['total_amount'] ?? 0) as num).toDouble(),
        occupiedCount: (m['occupied_count'] ?? 1) as int,
        perTenantShare: ((m['per_tenant_share'] ?? 0) as num).toDouble(),
        photoUrl: (m['photo_url'] ?? '') as String,
        readingType: (m['reading_type'] ?? 'monthly') as String,
        status: (m['status'] ?? 'pending_owner') as String,
        billingMonth: (m['billing_month'] ?? '') as String,
        autoPublishAt: DateTime.tryParse((m['auto_publish_at'] ?? '').toString()),
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class PgInvoice {
  final String id;
  final String orgId;
  final String propertyId;
  final String tenancyId;
  final String? tenantUserId;
  final String billingMonth;
  final double rentAmount;
  final double electricityAmount;
  final double lateFee;
  final double paidAmount;
  final String? meterReadingId;
  final double totalAmount;
  final String status;

  const PgInvoice({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.tenancyId,
    required this.tenantUserId,
    required this.billingMonth,
    required this.rentAmount,
    required this.electricityAmount,
    required this.lateFee,
    required this.paidAmount,
    required this.meterReadingId,
    required this.totalAmount,
    required this.status,
  });

  double get balanceDue => (totalAmount - paidAmount).clamp(0, double.infinity);

  factory PgInvoice.fromMap(Map<String, dynamic> m) => PgInvoice(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        tenancyId: m['tenancy_id'] as String,
        tenantUserId: m['tenant_user_id'] as String?,
        billingMonth: (m['billing_month'] ?? '') as String,
        rentAmount: ((m['rent_amount'] ?? 0) as num).toDouble(),
        electricityAmount: ((m['electricity_amount'] ?? 0) as num).toDouble(),
        lateFee: ((m['late_fee'] ?? 0) as num).toDouble(),
        paidAmount: ((m['paid_amount'] ?? 0) as num).toDouble(),
        meterReadingId: m['meter_reading_id'] as String?,
        totalAmount: ((m['total_amount'] ?? 0) as num).toDouble(),
        status: (m['status'] ?? 'unpaid') as String,
      );
}

class PgPayment {
  final String id;
  final String orgId;
  final String propertyId;
  final String invoiceId;
  final String tenancyId;
  final double amount;
  final String mode;
  final String utrNumber;
  final String proofUrl;
  final String receiptNo;
  final String status;
  final DateTime createdAt;

  const PgPayment({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.invoiceId,
    required this.tenancyId,
    required this.amount,
    required this.mode,
    required this.utrNumber,
    required this.proofUrl,
    required this.receiptNo,
    required this.status,
    required this.createdAt,
  });

  factory PgPayment.fromMap(Map<String, dynamic> m) => PgPayment(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        invoiceId: m['invoice_id'] as String,
        tenancyId: m['tenancy_id'] as String,
        amount: ((m['amount'] ?? 0) as num).toDouble(),
        mode: (m['mode'] ?? 'upi') as String,
        utrNumber: (m['utr_number'] ?? '') as String,
        proofUrl: (m['proof_url'] ?? '') as String,
        receiptNo: (m['receipt_no'] ?? '') as String,
        status: (m['status'] ?? 'pending_verification') as String,
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class PgCashEntry {
  final String id;
  final String orgId;
  final String propertyId;
  final String entryType;
  final String category;
  final double amount;
  final String description;
  final String receiptUrl;
  final String handoverStatus;
  final DateTime createdAt;

  const PgCashEntry({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.entryType,
    required this.category,
    required this.amount,
    required this.description,
    required this.receiptUrl,
    required this.handoverStatus,
    required this.createdAt,
  });

  factory PgCashEntry.fromMap(Map<String, dynamic> m) => PgCashEntry(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        entryType: (m['entry_type'] ?? 'expense') as String,
        category: (m['category'] ?? 'general') as String,
        amount: ((m['amount'] ?? 0) as num).toDouble(),
        description: (m['description'] ?? '') as String,
        receiptUrl: (m['receipt_url'] ?? '') as String,
        handoverStatus: (m['handover_status'] ?? 'open') as String,
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class PgComplaint {
  final String id;
  final String orgId;
  final String propertyId;
  final String? roomId;
  final String category;
  final String priority;
  final String description;
  final String photoUrl;
  final String status;
  final DateTime slaDeadline;
  final DateTime createdAt;

  const PgComplaint({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.roomId,
    required this.category,
    required this.priority,
    required this.description,
    required this.photoUrl,
    required this.status,
    required this.slaDeadline,
    required this.createdAt,
  });

  bool get isSlaBreached =>
      status != 'resolved' && DateTime.now().isAfter(slaDeadline);

  factory PgComplaint.fromMap(Map<String, dynamic> m) => PgComplaint(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        roomId: m['room_id'] as String?,
        category: (m['category'] ?? 'Maintenance') as String,
        priority: (m['priority'] ?? 'normal') as String,
        description: (m['description'] ?? '') as String,
        photoUrl: (m['photo_url'] ?? '') as String,
        status: (m['status'] ?? 'open') as String,
        slaDeadline: DateTime.tryParse((m['sla_deadline'] ?? '').toString()) ?? DateTime.now(),
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class PgVisitor {
  final String id;
  final String orgId;
  final String propertyId;
  final String visitorName;
  final String visitorPhone;
  final String purpose;
  final String status;
  final DateTime expectedAt;

  const PgVisitor({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.visitorName,
    required this.visitorPhone,
    required this.purpose,
    required this.status,
    required this.expectedAt,
  });

  factory PgVisitor.fromMap(Map<String, dynamic> m) => PgVisitor(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        visitorName: (m['visitor_name'] ?? '') as String,
        visitorPhone: (m['visitor_phone'] ?? '') as String,
        purpose: (m['purpose'] ?? '') as String,
        status: (m['status'] ?? 'expected') as String,
        expectedAt: DateTime.tryParse((m['expected_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class PgNotice {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;

  const PgNotice({required this.id, required this.title, required this.body, required this.createdAt});

  factory PgNotice.fromMap(Map<String, dynamic> m) => PgNotice(
        id: m['id'] as String,
        title: (m['title'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class PgDocumentItem {
  final String id;
  final String title;
  final String docType;
  final String fileUrl;
  final String? tenancyId;

  const PgDocumentItem({
    required this.id,
    required this.title,
    required this.docType,
    required this.fileUrl,
    this.tenancyId,
  });

  factory PgDocumentItem.fromMap(Map<String, dynamic> m) => PgDocumentItem(
        id: m['id'] as String,
        title: (m['title'] ?? '') as String,
        docType: (m['doc_type'] ?? 'other') as String,
        fileUrl: (m['file_url'] ?? '') as String,
        tenancyId: m['tenancy_id'] as String?,
      );
}

class PgMember {
  final String userId;
  final String role;
  final String? assignedPropertyId;
  final String fullName;
  final String phone;
  final String recoveryEmail;

  const PgMember({
    required this.userId,
    required this.role,
    required this.assignedPropertyId,
    required this.fullName,
    required this.phone,
    required this.recoveryEmail,
  });
}

class PgLead {
  final String id;
  final String orgId;
  final String propertyId;
  final String? heldBedId;
  final String name;
  final String phone;
  final String source;
  final String stage;
  final double tokenAmount;
  final String notes;
  final DateTime createdAt;

  const PgLead({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.heldBedId,
    required this.name,
    required this.phone,
    required this.source,
    required this.stage,
    required this.tokenAmount,
    required this.notes,
    required this.createdAt,
  });

  factory PgLead.fromMap(Map<String, dynamic> m) => PgLead(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        heldBedId: m['held_bed_id'] as String?,
        name: (m['name'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        source: (m['source'] ?? 'Walk-in') as String,
        stage: (m['stage'] ?? 'enquiry') as String,
        tokenAmount: ((m['token_amount'] ?? 0) as num).toDouble(),
        notes: (m['notes'] ?? '') as String,
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class PgRoomTransfer {
  final String id;
  final String orgId;
  final String propertyId;
  final String tenancyId;
  final String fromBedId;
  final String toBedId;
  final double newMonthlyRent;
  final double meterSnapshot;
  final String reason;
  final String status;

  const PgRoomTransfer({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.tenancyId,
    required this.fromBedId,
    required this.toBedId,
    required this.newMonthlyRent,
    required this.meterSnapshot,
    required this.reason,
    required this.status,
  });

  factory PgRoomTransfer.fromMap(Map<String, dynamic> m) => PgRoomTransfer(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        tenancyId: m['tenancy_id'] as String,
        fromBedId: m['from_bed_id'] as String,
        toBedId: m['to_bed_id'] as String,
        newMonthlyRent: ((m['new_monthly_rent'] ?? 0) as num).toDouble(),
        meterSnapshot: ((m['meter_snapshot'] ?? 0) as num).toDouble(),
        reason: (m['reason'] ?? '') as String,
        status: (m['status'] ?? 'pending') as String,
      );
}

class PgStaffExpense {
  final String id;
  final String orgId;
  final String propertyId;
  final String category;
  final String staffOrVendorName;
  final double amount;
  final String expenseMonth;
  final String paymentMode;
  final String receiptUrl;
  final String notes;

  const PgStaffExpense({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.category,
    required this.staffOrVendorName,
    required this.amount,
    required this.expenseMonth,
    required this.paymentMode,
    required this.receiptUrl,
    required this.notes,
  });

  factory PgStaffExpense.fromMap(Map<String, dynamic> m) => PgStaffExpense(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        category: (m['category'] ?? 'other') as String,
        staffOrVendorName: (m['staff_or_vendor_name'] ?? '') as String,
        amount: ((m['amount'] ?? 0) as num).toDouble(),
        expenseMonth: (m['expense_month'] ?? '') as String,
        paymentMode: (m['payment_mode'] ?? 'upi') as String,
        receiptUrl: (m['receipt_url'] ?? '') as String,
        notes: (m['notes'] ?? '') as String,
      );
}

class PgSettlement {
  final String id;
  final String orgId;
  final String propertyId;
  final String tenancyId;
  final double depositHeld;
  final double finalRentDue;
  final double finalElectricityDue;
  final double deductions;
  final String deductionReason;
  final String evidenceUrl;
  final double netRefund;
  final String refundUtr;
  final String status;

  const PgSettlement({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.tenancyId,
    required this.depositHeld,
    required this.finalRentDue,
    required this.finalElectricityDue,
    required this.deductions,
    required this.deductionReason,
    required this.evidenceUrl,
    required this.netRefund,
    required this.refundUtr,
    required this.status,
  });

  factory PgSettlement.fromMap(Map<String, dynamic> m) => PgSettlement(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        tenancyId: m['tenancy_id'] as String,
        depositHeld: ((m['deposit_held'] ?? 0) as num).toDouble(),
        finalRentDue: ((m['final_rent_due'] ?? 0) as num).toDouble(),
        finalElectricityDue: ((m['final_electricity_due'] ?? 0) as num).toDouble(),
        deductions: ((m['deductions'] ?? 0) as num).toDouble(),
        deductionReason: (m['deduction_reason'] ?? '') as String,
        evidenceUrl: (m['evidence_url'] ?? '') as String,
        netRefund: ((m['net_refund'] ?? 0) as num).toDouble(),
        refundUtr: (m['refund_utr'] ?? '') as String,
        status: (m['status'] ?? 'pending_owner') as String,
      );
}

class PgLeaveRequest {
  final String id;
  final String orgId;
  final String propertyId;
  final String tenancyId;
  final DateTime fromDate;
  final DateTime toDate;
  final String reason;
  final String status;

  const PgLeaveRequest({
    required this.id,
    required this.orgId,
    required this.propertyId,
    required this.tenancyId,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.status,
  });

  factory PgLeaveRequest.fromMap(Map<String, dynamic> m) => PgLeaveRequest(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        propertyId: m['property_id'] as String,
        tenancyId: m['tenancy_id'] as String,
        fromDate: DateTime.tryParse((m['from_date'] ?? '').toString()) ?? DateTime.now(),
        toDate: DateTime.tryParse((m['to_date'] ?? '').toString()) ?? DateTime.now(),
        reason: (m['reason'] ?? '') as String,
        status: (m['status'] ?? 'notified') as String,
      );
}

class PgAuditLog {
  final String id;
  final String action;
  final String entityType;
  final DateTime createdAt;

  const PgAuditLog({
    required this.id,
    required this.action,
    required this.entityType,
    required this.createdAt,
  });

  factory PgAuditLog.fromMap(Map<String, dynamic> m) => PgAuditLog(
        id: m['id'] as String,
        action: (m['action'] ?? '') as String,
        entityType: (m['entity_type'] ?? '') as String,
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}
