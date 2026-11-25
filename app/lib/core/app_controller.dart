import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'billing_math.dart';
import 'brand_config.dart';
import 'l10n.dart';
import 'models.dart';

class AppController extends ChangeNotifier {
  AppController(this._baseBrand) : brand = _baseBrand;

  final BrandConfig _baseBrand;
  BrandConfig brand;

  AppLang lang = AppLang.en;
  bool loading = false;
  bool busy = false;
  String? errorMessage;

  // Session & role
  User? currentUser;
  String userFullName = '';
  String userPhone = '';
  String userRecoveryEmail = '';
  String role = ''; // 'owner', 'caretaker', 'tenant'
  String? assignedPropertyId;
  bool needsOrgSetup = false;
  bool caretakerUnassigned = false;
  bool ownerGroundOpsMode = false;

  // 22-Table Enterprise Store
  PgOrganization? org;
  List<PgProperty> properties = [];
  List<PgRoom> rooms = [];
  List<PgBed> beds = [];
  List<PgTenancy> tenancies = [];
  List<PgMeterReading> meterReadings = [];
  List<PgInvoice> invoices = [];
  List<PgPayment> payments = [];
  List<PgCashEntry> cashEntries = [];
  List<PgComplaint> complaints = [];
  List<PgVisitor> visitors = [];
  List<PgNotice> notices = [];
  List<PgDocumentItem> documents = [];
  List<PgMember> members = [];
  List<PgLead> leads = [];
  List<PgRoomTransfer> roomTransfers = [];
  List<PgStaffExpense> staffExpenses = [];
  List<PgSettlement> settlements = [];
  List<PgLeaveRequest> leaveRequests = [];
  List<PgAuditLog> auditLogs = [];

  SupabaseClient get _sb => Supabase.instance.client;
  String t(String key) => L10n.tr(key, lang);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString('nivanta_lang');
    if (savedLang == 'hi') lang = AppLang.hi;

    if (!brand.isSupabaseConfigured) {
      notifyListeners();
      return;
    }

    currentUser = _sb.auth.currentUser;
    if (currentUser != null) {
      await loadWorkspace();
    } else {
      notifyListeners();
    }
  }

  Future<void> toggleLanguage() async {
    lang = lang == AppLang.en ? AppLang.hi : AppLang.en;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nivanta_lang', lang == AppLang.hi ? 'hi' : 'en');
    if (currentUser != null && brand.isSupabaseConfigured) {
      try {
        await _sb.from('profiles').update({
          'preferred_lang': lang == AppLang.hi ? 'hi' : 'en',
        }).eq('user_id', currentUser!.id);
      } catch (_) {}
    }
  }

  void setOwnerGroundOps(bool enabled) {
    ownerGroundOpsMode = enabled;
    notifyListeners();
  }

  String _normalizePhone(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  Future<void> signIn(String identifier, String password) async {
    await _runGuarded(() async {
      final cleanId = identifier.trim();
      if (cleanId.contains('@')) {
        final res = await _sb.auth.signInWithPassword(email: cleanId, password: password);
        currentUser = res.user;
      } else {
        final resp = await _sb.functions.invoke(
          'auth-phone-login',
          body: {'identifier': cleanId, 'password': password},
        );
        if (resp.status != 200) {
          final err = (resp.data is Map ? resp.data['error'] : null) ?? 'Login failed';
          throw Exception(err.toString());
        }
        final sessionMap = resp.data['session'] as Map<String, dynamic>?;
        final refreshToken = sessionMap?['refresh_token'] as String?;
        if (refreshToken == null) throw Exception('Invalid session returned');
        final authRes = await _sb.auth.setSession(refreshToken);
        currentUser = authRes.user;
      }
      await loadWorkspace();
    });
  }

  Future<void> signUpOwner({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    await _runGuarded(() async {
      final normPhone = _normalizePhone(phone);
      if (normPhone.length != 10) {
        throw Exception('Enter a valid 10-digit mobile number');
      }
      final authEmail = email.trim().contains('@')
          ? email.trim()
          : '$normPhone@auth.nivanta.local';

      final res = await _sb.auth.signUp(
        email: authEmail,
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': normPhone,
          'recovery_email': email.trim().contains('@') ? email.trim() : '',
        },
      );
      currentUser = res.user;
      if (res.session == null) {
        throw Exception('Account created. Verify your email, then sign in.');
      }
      await loadWorkspace();
    });
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _runGuarded(() async {
      await _sb.auth.resetPasswordForEmail(email.trim());
    });
  }

  Future<void> updateRecoveryEmail(String email) async {
    await _runGuarded(() async {
      final clean = email.trim();
      await _sb.auth.updateUser(UserAttributes(email: clean));
      await _sb.from('profiles').update({'recovery_email': clean}).eq('user_id', currentUser!.id);
      userRecoveryEmail = clean;
    });
  }

  Future<void> changeOwnPassword(String newPassword) async {
    await _runGuarded(() async {
      await _sb.auth.updateUser(UserAttributes(password: newPassword));
    });
  }

  Future<void> signOut() async {
    await _sb.auth.signOut();
    currentUser = null;
    org = null;
    role = '';
    assignedPropertyId = null;
    needsOrgSetup = false;
    caretakerUnassigned = false;
    ownerGroundOpsMode = false;
    brand = _baseBrand;
    properties = [];
    rooms = [];
    beds = [];
    tenancies = [];
    meterReadings = [];
    invoices = [];
    payments = [];
    cashEntries = [];
    complaints = [];
    visitors = [];
    notices = [];
    documents = [];
    members = [];
    leads = [];
    roomTransfers = [];
    staffExpenses = [];
    settlements = [];
    leaveRequests = [];
    auditLogs = [];
    notifyListeners();
  }

  Future<void> loadWorkspace({bool quiet = false}) async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) return;
    currentUser = _sb.auth.currentUser;
    if (!quiet) {
      loading = true;
      caretakerUnassigned = false;
      errorMessage = null;
      notifyListeners();
    }

    try {
      final boot = await Future.wait<dynamic>(<Future<dynamic>>[
        _sb.from('profiles').select().eq('user_id', uid).maybeSingle(),
        _sb.from('org_memberships').select().eq('user_id', uid).eq('is_active', true),
      ]);

      final prof = boot[0] as Map<String, dynamic>?;
      if (prof != null) {
        userFullName = (prof['full_name'] ?? '') as String;
        userPhone = (prof['phone'] ?? '') as String;
        userRecoveryEmail = (prof['recovery_email'] ?? '') as String;
        if (prof['preferred_lang'] == 'hi') lang = AppLang.hi;
      }

      final memRows = boot[1] as List;
      if (memRows.isEmpty) {
        needsOrgSetup = true;
        loading = false;
        notifyListeners();
        return;
      }

      needsOrgSetup = false;
      final mem = memRows.first;
      final orgId = mem['org_id'] as String;
      role = mem['role'] as String;
      assignedPropertyId = mem['assigned_property_id'] as String?;

      // Parallelize org fetch + all workspace tables + role-specific tables into ONE round-trip batch!
      final isStaff = role == 'owner' || role == 'caretaker';
      final isOwner = role == 'owner';

      final futures = <Future<dynamic>>[
        _sb.from('organizations').select().eq('id', orgId).single(),
        _sb.from('properties').select().eq('org_id', orgId).order('created_at'),
        _sb.from('rooms').select().eq('org_id', orgId).order('floor_no').order('room_no'),
        _sb.from('beds').select().eq('org_id', orgId).order('bed_label'),
        _sb.from('tenancies').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('meter_readings').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('invoices').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('payments').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('cash_ledger').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('complaints').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('visitors').select().eq('org_id', orgId).order('expected_at', ascending: false),
        _sb.from('notices').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('documents').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('room_transfers').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('settlements').select().eq('org_id', orgId).order('created_at', ascending: false),
        _sb.from('leave_requests').select().eq('org_id', orgId).order('created_at', ascending: false),
        if (isStaff) _sb.from('leads').select().eq('org_id', orgId).order('created_at', ascending: false),
        if (isOwner) _sb.from('staff_expenses').select().eq('org_id', orgId).order('created_at', ascending: false),
        if (isOwner) _sb.from('audit_logs').select().eq('org_id', orgId).order('created_at', ascending: false).limit(40),
        if (isOwner) _sb.from('org_memberships').select().eq('org_id', orgId).eq('is_active', true),
      ];

      final results = await Future.wait(futures);

      final orgRow = results[0] as Map<String, dynamic>;
      org = PgOrganization.fromMap(orgRow);
      brand = _baseBrand.copyWith(
        appName: org!.name,
        primaryColor: BrandConfig.parseHexColor(org!.primaryColor, _baseBrand.primaryColor),
        accentColor: BrandConfig.parseHexColor(org!.accentColor, _baseBrand.accentColor),
      );

      final allProps = (results[1] as List).map((e) => PgProperty.fromMap(e)).toList();

      // Strict Caretaker-to-PG scoping: a caretaker operates ONLY the PG assigned by the Owner.
      String? caretakerPropId;
      if (role == 'caretaker') {
        if (assignedPropertyId != null && allProps.any((p) => p.id == assignedPropertyId)) {
          caretakerPropId = assignedPropertyId;
        } else if (allProps.length == 1) {
          caretakerPropId = allProps.first.id;
        } else {
          caretakerUnassigned = true;
          properties = [];
          rooms = [];
          beds = [];
          tenancies = [];
          meterReadings = [];
          invoices = [];
          payments = [];
          cashEntries = [];
          complaints = [];
          visitors = [];
          notices = [];
          documents = [];
          roomTransfers = [];
          settlements = [];
          leaveRequests = [];
          leads = [];
          loading = false;
          notifyListeners();
          return;
        }
      }

      List<dynamic> scopeRows(dynamic raw, {bool allowNullProp = false}) {
        final list = raw as List;
        if (caretakerPropId == null) return list;
        return list.where((e) {
          final p = e['property_id'] as String?;
          return p == caretakerPropId || (allowNullProp && p == null);
        }).toList();
      }

      properties = caretakerPropId == null
          ? allProps
          : allProps.where((p) => p.id == caretakerPropId).toList();
      rooms = scopeRows(results[2]).map((e) => PgRoom.fromMap(e)).toList();
      beds = scopeRows(results[3]).map((e) => PgBed.fromMap(e)).toList();
      tenancies = scopeRows(results[4]).map((e) => PgTenancy.fromMap(e)).toList();
      meterReadings = scopeRows(results[5]).map((e) => PgMeterReading.fromMap(e)).toList();
      invoices = scopeRows(results[6]).map((e) => PgInvoice.fromMap(e)).toList();
      payments = scopeRows(results[7]).map((e) => PgPayment.fromMap(e)).toList();
      cashEntries = scopeRows(results[8]).map((e) => PgCashEntry.fromMap(e)).toList();
      complaints = scopeRows(results[9]).map((e) => PgComplaint.fromMap(e)).toList();
      visitors = scopeRows(results[10]).map((e) => PgVisitor.fromMap(e)).toList();
      notices = scopeRows(results[11], allowNullProp: true).map((e) => PgNotice.fromMap(e)).toList();
      documents = scopeRows(results[12], allowNullProp: true).map((e) => PgDocumentItem.fromMap(e)).toList();
      roomTransfers = scopeRows(results[13]).map((e) => PgRoomTransfer.fromMap(e)).toList();
      settlements = scopeRows(results[14]).map((e) => PgSettlement.fromMap(e)).toList();
      leaveRequests = scopeRows(results[15]).map((e) => PgLeaveRequest.fromMap(e)).toList();

      int idx = 16;
      if (isStaff) {
        leads = scopeRows(results[idx++]).map((e) => PgLead.fromMap(e)).toList();
      }

      if (isOwner) {
        staffExpenses = (results[idx++] as List).map((e) => PgStaffExpense.fromMap(e)).toList();
        auditLogs = (results[idx++] as List).map((e) => PgAuditLog.fromMap(e)).toList();

        final orgMems = results[idx++] as List;
        final uids = orgMems.map((m) => m['user_id'] as String).toSet().toList();
        final profs = uids.isEmpty
            ? <dynamic>[]
            : await _sb.from('profiles').select().inFilter('user_id', uids);
        final profMap = {for (final p in profs) p['user_id'] as String: p};
        members = orgMems.map((m) {
          final p = profMap[m['user_id']] as Map<String, dynamic>?;
          return PgMember(
            userId: m['user_id'] as String,
            role: m['role'] as String,
            assignedPropertyId: m['assigned_property_id'] as String?,
            fullName: (p?['full_name'] ?? '') as String,
            phone: (p?['phone'] ?? '') as String,
            recoveryEmail: (p?['recovery_email'] ?? '') as String,
          );
        }).toList();
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> bootstrapOwnerOrg({
    required String orgName,
    required String upiId,
    required bool seedSample,
  }) async {
    await _runGuarded(() async {
      await _sb.rpc('bootstrap_owner_org', params: {
        'p_org_name': orgName.trim(),
        'p_upi_id': upiId.trim(),
        'p_seed_sample': seedSample,
      });
      await loadWorkspace();
    });
  }

  Future<String> uploadEvidenceBytes(String folder, Uint8List bytes, String ext) async {
    final orgId = org!.id;
    final path = '$orgId/$folder/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _sb.storage.from('pg-evidence').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: ext == 'png' ? 'image/png' : 'image/jpeg'),
        );
    return _sb.storage.from('pg-evidence').getPublicUrl(path);
  }

  int graceDaysForProperty(String propertyId) {
    for (final p in properties) {
      if (p.id == propertyId) return p.defaultGraceDays;
    }
    return 7;
  }

  Future<void> addProperty({
    required String name,
    required String city,
    required String address,
    required double electricityRate,
    int defaultGraceDays = 7,
  }) async {
    await _runGuarded(() async {
      await _sb.from('properties').insert({
        'org_id': org!.id,
        'name': name.trim(),
        'city': city.trim(),
        'address': address.trim(),
        'electricity_rate': electricityRate,
        'default_grace_days': defaultGraceDays,
      });
      await loadWorkspace(quiet: true);
    });
  }

  Future<void> updatePropertySettings({
    required String propertyId,
    required double electricityRate,
    required int defaultGraceDays,
  }) async {
    await _runGuarded(() async {
      await _sb.from('properties').update({
        'electricity_rate': electricityRate,
        'default_grace_days': defaultGraceDays,
      }).eq('id', propertyId);
      // Sync PG-wide grace buffer onto active tenancies of this PG
      await _sb
          .from('tenancies')
          .update({'grace_days': defaultGraceDays})
          .eq('property_id', propertyId)
          .neq('status', 'checked_out');
      await loadWorkspace(quiet: true);
    });
  }

  Future<void> addRoomWithBeds({
    required String propertyId,
    required int floorNo,
    required String roomNo,
    required int sharingType,
    required double defaultRent,
    required double initialMeterReading,
  }) async {
    await _runGuarded(() async {
      final roomRow = await _sb.from('rooms').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'floor_no': floorNo,
        'room_no': roomNo.trim(),
        'sharing_type': sharingType,
        'default_rent': defaultRent,
        'last_meter_reading': initialMeterReading,
      }).select().single();

      const labels = ['A', 'B', 'C', 'D', 'E', 'F'];
      final bedInserts = List.generate(
        sharingType,
        (i) => {
          'org_id': org!.id,
          'property_id': propertyId,
          'room_id': roomRow['id'],
          'bed_label': labels[i],
          'status': 'vacant',
        },
      );
      await _sb.from('beds').insert(bedInserts);
      await loadWorkspace();
    });
  }

  Future<void> checkInTenant({
    required PgBed bed,
    required String tenantName,
    required String tenantPhone,
    required double monthlyRent,
    required double securityDeposit,
    required String billingCycle,
    int? graceDays,
    DateTime? joinDate,
    String? initialPassword,
    String? tenantEmail,
  }) async {
    await _runGuarded(() async {
      String? tenantUid;
      final normPhone = _normalizePhone(tenantPhone);
      final effectiveGrace = graceDays ?? graceDaysForProperty(bed.propertyId);
      final effectiveJoin = joinDate ?? DateTime.now();

      if (initialPassword != null && initialPassword.trim().length >= 6 && normPhone.length == 10) {
        final resp = await _sb.functions.invoke('manage-member', body: {
          'action': 'create',
          'org_id': org!.id,
          'role': 'tenant',
          'full_name': tenantName.trim(),
          'phone': normPhone,
          'email': tenantEmail?.trim() ?? '',
          'password': initialPassword.trim(),
          'assigned_property_id': bed.propertyId,
        });
        if (resp.status == 200 && resp.data is Map) {
          tenantUid = resp.data['user_id'] as String?;
        }
      }

      final tenRow = await _sb.from('tenancies').insert({
        'org_id': org!.id,
        'property_id': bed.propertyId,
        'room_id': bed.roomId,
        'bed_id': bed.id,
        'tenant_user_id': tenantUid,
        'tenant_name': tenantName.trim(),
        'tenant_phone': normPhone,
        'monthly_rent': monthlyRent,
        'security_deposit': securityDeposit,
        'billing_cycle': billingCycle,
        'grace_days': effectiveGrace,
        'join_date': DateFormat('yyyy-MM-dd').format(effectiveJoin),
        'status': 'active',
      }).select().single();

      await _sb.from('beds').update({'status': 'occupied'}).eq('id', bed.id);

      final firstRent = BillingMath.calculateFirstCycleRent(
        monthlyRent: monthlyRent,
        joinDate: effectiveJoin,
        billingCycle: billingCycle,
      );
      final monthKey = DateFormat('yyyy-MM').format(DateTime.now());
      await _sb.from('invoices').insert({
        'org_id': org!.id,
        'property_id': bed.propertyId,
        'tenancy_id': tenRow['id'],
        'tenant_user_id': tenantUid,
        'billing_month': monthKey,
        'rent_amount': firstRent,
        'electricity_amount': 0,
        'total_amount': firstRent,
        'status': 'unpaid',
      });

      await loadWorkspace(quiet: true);
    });
  }

  Future<void> updateTenantRules({
    required String tenancyId,
    required String billingCycle,
    required double monthlyRent,
    int? graceDays,
    DateTime? joinDate,
  }) async {
    await _runGuarded(() async {
      await _sb.from('tenancies').update({
        'billing_cycle': billingCycle,
        'monthly_rent': monthlyRent,
        'grace_days': ?graceDays,
        if (joinDate != null) 'join_date': DateFormat('yyyy-MM-dd').format(joinDate),
      }).eq('id', tenancyId);
      await loadWorkspace(quiet: true);
    });
  }

  // Monthly Rent Batch Generator
  Future<int> runMonthlyRentBilling({String? billingMonth}) async {
    int count = 0;
    await _runGuarded(() async {
      final month = billingMonth ?? DateFormat('yyyy-MM').format(DateTime.now());
      final res = await _sb.rpc('generate_monthly_rent_invoices', params: {
        'p_org_id': org!.id,
        'p_billing_month': month,
      });
      count = (res as num?)?.toInt() ?? 0;
      await loadWorkspace();
    });
    return count;
  }

  // Leads CRM
  Future<void> addLead({
    required String propertyId,
    required String name,
    required String phone,
    required String source,
    required String stage,
    String? heldBedId,
    double tokenAmount = 0,
    String notes = '',
  }) async {
    await _runGuarded(() async {
      await _sb.from('leads').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'held_bed_id': heldBedId,
        'name': name.trim(),
        'phone': _normalizePhone(phone),
        'source': source,
        'stage': stage,
        'token_amount': tokenAmount,
        'notes': notes.trim(),
        'created_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  Future<void> updateLeadStage(String leadId, String stage) async {
    await _runGuarded(() async {
      await _sb.from('leads').update({'stage': stage}).eq('id', leadId);
      await loadWorkspace();
    });
  }

  // Room Transfers
  Future<void> requestRoomTransfer({
    required PgTenancy tenancy,
    required PgBed toBed,
    required double newMonthlyRent,
    required double meterSnapshot,
    required String reason,
  }) async {
    await _runGuarded(() async {
      await _sb.from('room_transfers').insert({
        'org_id': org!.id,
        'property_id': tenancy.propertyId,
        'tenancy_id': tenancy.id,
        'from_bed_id': tenancy.bedId,
        'to_bed_id': toBed.id,
        'new_monthly_rent': newMonthlyRent,
        'meter_snapshot': meterSnapshot,
        'reason': reason.trim(),
        'status': 'pending',
        'requested_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  Future<void> approveRoomTransfer(String transferId) async {
    await _runGuarded(() async {
      await _sb.rpc('approve_room_transfer', params: {'p_transfer_id': transferId});
      await loadWorkspace();
    });
  }

  // Deposit Settlements
  Future<void> proposeDepositSettlement({
    required PgTenancy tenancy,
    required double finalRentDue,
    required double finalElectricityDue,
    required double deductions,
    required String deductionReason,
    Uint8List? evidenceBytes,
  }) async {
    await _runGuarded(() async {
      String url = '';
      if (evidenceBytes != null) {
        url = await uploadEvidenceBytes('settlements', evidenceBytes, 'jpg');
      }
      final netRefund = (tenancy.securityDeposit - finalRentDue - finalElectricityDue - deductions)
          .clamp(0, double.infinity);

      await _sb.from('settlements').insert({
        'org_id': org!.id,
        'property_id': tenancy.propertyId,
        'tenancy_id': tenancy.id,
        'deposit_held': tenancy.securityDeposit,
        'final_rent_due': finalRentDue,
        'final_electricity_due': finalElectricityDue,
        'deductions': deductions,
        'deduction_reason': deductionReason.trim(),
        'evidence_url': url,
        'net_refund': netRefund,
        'status': 'pending_owner',
        'created_by': currentUser!.id,
      });

      await _sb.from('tenancies').update({
        'status': 'checkout_pending',
        'proposed_deduction': deductions,
        'deduction_reason': deductionReason.trim(),
        'deduction_photo_url': url,
      }).eq('id', tenancy.id);

      await loadWorkspace();
    });
  }

  Future<void> finalizeDepositSettlement(String settlementId, {String refundUtr = ''}) async {
    await _runGuarded(() async {
      await _sb.rpc('finalize_deposit_settlement', params: {
        'p_settlement_id': settlementId,
        'p_refund_utr': refundUtr.trim(),
      });
      await loadWorkspace();
    });
  }

  Future<void> submitCheckoutRecommendation({
    required String tenancyId,
    required double deduction,
    required String reason,
    Uint8List? photoBytes,
  }) async {
    final ten = tenancies.firstWhere((t) => t.id == tenancyId);
    await proposeDepositSettlement(
      tenancy: ten,
      finalRentDue: 0,
      finalElectricityDue: 0,
      deductions: deduction,
      deductionReason: reason,
      evidenceBytes: photoBytes,
    );
  }

  Future<void> approveCheckout(String tenancyId) async {
    await _runGuarded(() async {
      await _sb.rpc('approve_checkout', params: {'p_tenancy_id': tenancyId});
      await loadWorkspace();
    });
  }

  // Staff Payroll & Owner Expenses
  Future<void> addStaffExpense({
    required String propertyId,
    required String category,
    required String staffOrVendorName,
    required double amount,
    required String paymentMode,
    String notes = '',
    Uint8List? receiptBytes,
  }) async {
    await _runGuarded(() async {
      String url = '';
      if (receiptBytes != null) {
        url = await uploadEvidenceBytes('payroll', receiptBytes, 'jpg');
      }
      await _sb.from('staff_expenses').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'category': category,
        'staff_or_vendor_name': staffOrVendorName.trim(),
        'amount': amount,
        'expense_month': DateFormat('yyyy-MM').format(DateTime.now()),
        'payment_mode': paymentMode,
        'receipt_url': url,
        'notes': notes.trim(),
        'recorded_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  // Documents & KYC Upload
  Future<void> uploadDocument({
    required String title,
    required String docType,
    required Uint8List fileBytes,
    String? propertyId,
    String? tenancyId,
  }) async {
    await _runGuarded(() async {
      final url = await uploadEvidenceBytes('docs', fileBytes, 'jpg');
      await _sb.from('documents').insert({
        'org_id': org!.id,
        'property_id': propertyId ?? (properties.isNotEmpty ? properties.first.id : null),
        'tenancy_id': tenancyId,
        'title': title.trim(),
        'doc_type': docType,
        'file_url': url,
        'uploaded_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  // Tenant Leave Request
  Future<void> submitLeaveRequest({
    required PgTenancy tenancy,
    required DateTime fromDate,
    required DateTime toDate,
    required String reason,
  }) async {
    await _runGuarded(() async {
      await _sb.from('leave_requests').insert({
        'org_id': org!.id,
        'property_id': tenancy.propertyId,
        'tenancy_id': tenancy.id,
        'tenant_user_id': currentUser!.id,
        'from_date': DateFormat('yyyy-MM-dd').format(fromDate),
        'to_date': DateFormat('yyyy-MM-dd').format(toDate),
        'reason': reason.trim(),
      });
      await loadWorkspace();
    });
  }

  // Sub-Meters & Payments
  Future<void> submitMeterReading({
    required PgRoom room,
    required double currentReading,
    required double ratePerUnit,
    required String readingType,
    Uint8List? photoBytes,
  }) async {
    await _runGuarded(() async {
      final activeCount = activeTenanciesForRoom(room.id).length;
      final split = BillingMath.calculateElectricitySplit(
        previousReading: room.lastMeterReading,
        currentReading: currentReading,
        ratePerUnit: ratePerUnit,
        occupiedCount: activeCount,
      );
      String photoUrl = '';
      if (photoBytes != null) {
        photoUrl = await uploadEvidenceBytes('meters', photoBytes, 'jpg');
      }
      await _sb.from('meter_readings').insert({
        'org_id': org!.id,
        'property_id': room.propertyId,
        'room_id': room.id,
        'previous_reading': room.lastMeterReading,
        'current_reading': currentReading,
        'units': split.units,
        'rate_per_unit': ratePerUnit,
        'total_amount': split.totalAmount,
        'occupied_count': split.effectiveOccupants,
        'per_tenant_share': split.perTenantShare,
        'photo_url': photoUrl,
        'reading_type': readingType,
        'status': 'pending_owner',
        'billing_month': DateFormat('yyyy-MM').format(DateTime.now()),
        'submitted_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  Future<void> publishMeterReading(String readingId) async {
    await _runGuarded(() async {
      // Optimistic local UI update so taps respond immediately
      meterReadings = meterReadings
          .map((m) => m.id == readingId
              ? PgMeterReading(
                  id: m.id,
                  orgId: m.orgId,
                  propertyId: m.propertyId,
                  roomId: m.roomId,
                  previousReading: m.previousReading,
                  currentReading: m.currentReading,
                  units: m.units,
                  ratePerUnit: m.ratePerUnit,
                  totalAmount: m.totalAmount,
                  occupiedCount: m.occupiedCount,
                  perTenantShare: m.perTenantShare,
                  photoUrl: m.photoUrl,
                  readingType: m.readingType,
                  status: 'published',
                  billingMonth: m.billingMonth,
                  createdAt: m.createdAt,
                )
              : m)
          .toList();
      notifyListeners();
      try {
        await _sb.rpc('publish_meter_reading', params: {'p_reading_id': readingId});
        await loadWorkspace(quiet: true);
      } catch (e) {
        await loadWorkspace(quiet: true);
        rethrow;
      }
    });
  }

  Future<void> submitUtrPayment({
    required PgInvoice invoice,
    required String utrNumber,
    double? customAmount,
    Uint8List? proofBytes,
  }) async {
    await _runGuarded(() async {
      String proofUrl = '';
      if (proofBytes != null) {
        proofUrl = await uploadEvidenceBytes('payments', proofBytes, 'jpg');
      }
      final payAmt = customAmount ?? invoice.balanceDue;
      await _sb.from('payments').insert({
        'org_id': org!.id,
        'property_id': invoice.propertyId,
        'invoice_id': invoice.id,
        'tenancy_id': invoice.tenancyId,
        'tenant_user_id': currentUser!.id,
        'amount': payAmt,
        'mode': 'upi',
        'utr_number': utrNumber.trim(),
        'proof_url': proofUrl,
        'status': 'pending_verification',
        'submitted_by': currentUser!.id,
      });
      await _sb.from('invoices').update({'status': 'pending_verification'}).eq('id', invoice.id);
      await loadWorkspace();
    });
  }

  Future<void> verifyPayment(String paymentId, bool approve) async {
    await _runGuarded(() async {
      payments = payments
          .map((p) => p.id == paymentId
              ? PgPayment(
                  id: p.id,
                  orgId: p.orgId,
                  propertyId: p.propertyId,
                  invoiceId: p.invoiceId,
                  tenancyId: p.tenancyId,
                  amount: p.amount,
                  mode: p.mode,
                  utrNumber: p.utrNumber,
                  proofUrl: p.proofUrl,
                  receiptNo: p.receiptNo,
                  status: approve ? 'verified' : 'flagged',
                  createdAt: p.createdAt,
                )
              : p)
          .toList();
      notifyListeners();
      try {
        await _sb.rpc('verify_payment', params: {'p_payment_id': paymentId, 'p_approve': approve});
        await loadWorkspace(quiet: true);
      } catch (e) {
        await loadWorkspace(quiet: true);
        rethrow;
      }
    });
  }

  Future<void> addCashLedgerEntry({
    required String propertyId,
    required String entryType,
    required String category,
    required double amount,
    required String description,
    String? tenancyId,
    Uint8List? receiptBytes,
  }) async {
    await _runGuarded(() async {
      String url = '';
      if (receiptBytes != null) {
        url = await uploadEvidenceBytes('receipts', receiptBytes, 'jpg');
      }
      await _sb.from('cash_ledger').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'caretaker_user_id': currentUser!.id,
        'entry_type': entryType,
        'category': category,
        'amount': amount,
        'description': description.trim(),
        'tenancy_id': tenancyId,
        'receipt_url': url,
        'handover_status': entryType == 'handover' ? 'received' : 'open',
      });
      await loadWorkspace();
    });
  }

  Future<void> markHandoverReceived(String propertyId, double amount) async {
    await _runGuarded(() async {
      await _sb.from('cash_ledger').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'caretaker_user_id': currentUser!.id,
        'entry_type': 'handover',
        'category': 'handover',
        'amount': amount,
        'description': 'Owner confirmed cash handover',
        'handover_status': 'received',
        'verified_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  Future<void> raiseComplaint({
    required String propertyId,
    String? roomId,
    String? tenancyId,
    required String category,
    required String priority,
    required String description,
    Uint8List? photoBytes,
  }) async {
    await _runGuarded(() async {
      String url = '';
      if (photoBytes != null) {
        url = await uploadEvidenceBytes('complaints', photoBytes, 'jpg');
      }
      await _sb.from('complaints').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'room_id': roomId,
        'tenancy_id': tenancyId,
        'raised_by': currentUser!.id,
        'category': category,
        'priority': priority,
        'description': description.trim(),
        'photo_url': url,
        'status': 'open',
      });
      await loadWorkspace();
    });
  }

  Future<void> updateComplaintStatus(String complaintId, String status) async {
    await _runGuarded(() async {
      complaints = complaints
          .map((k) => k.id == complaintId
              ? PgComplaint(
                  id: k.id,
                  orgId: k.orgId,
                  propertyId: k.propertyId,
                  roomId: k.roomId,
                  category: k.category,
                  priority: k.priority,
                  description: k.description,
                  photoUrl: k.photoUrl,
                  status: status,
                  slaDeadline: k.slaDeadline,
                  createdAt: k.createdAt,
                )
              : k)
          .toList();
      notifyListeners();
      try {
        await _sb.from('complaints').update({
          'status': status,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', complaintId);
        await loadWorkspace(quiet: true);
      } catch (e) {
        await loadWorkspace(quiet: true);
        rethrow;
      }
    });
  }

  Future<void> addVisitor({
    required String propertyId,
    String? roomId,
    required String name,
    required String phone,
    required String purpose,
  }) async {
    await _runGuarded(() async {
      await _sb.from('visitors').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'room_id': roomId,
        'tenant_user_id': role == 'tenant' ? currentUser!.id : null,
        'visitor_name': name.trim(),
        'visitor_phone': phone.trim(),
        'purpose': purpose.trim(),
        'status': 'expected',
        'created_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  Future<void> updateVisitorStatus(String visitorId, String status) async {
    await _runGuarded(() async {
      visitors = visitors
          .map((v) => v.id == visitorId
              ? PgVisitor(
                  id: v.id,
                  orgId: v.orgId,
                  propertyId: v.propertyId,
                  visitorName: v.visitorName,
                  visitorPhone: v.visitorPhone,
                  purpose: v.purpose,
                  status: status,
                  expectedAt: v.expectedAt,
                )
              : v)
          .toList();
      notifyListeners();
      try {
        await _sb.from('visitors').update({'status': status}).eq('id', visitorId);
        await loadWorkspace(quiet: true);
      } catch (e) {
        await loadWorkspace(quiet: true);
        rethrow;
      }
    });
  }

  Future<void> addNotice({required String title, required String body, String? propertyId}) async {
    await _runGuarded(() async {
      await _sb.from('notices').insert({
        'org_id': org!.id,
        'property_id': propertyId,
        'title': title.trim(),
        'body': body.trim(),
        'created_by': currentUser!.id,
      });
      await loadWorkspace();
    });
  }

  Future<void> updateOrgBranding({
    required String name,
    required String upiId,
    required String primaryHex,
    required int noticeDays,
    Uint8List? upiQrBytes,
  }) async {
    await _runGuarded(() async {
      String qrUrl = org?.ownerUpiQrUrl ?? '';
      if (upiQrBytes != null) {
        qrUrl = await uploadEvidenceBytes('qr', upiQrBytes, 'png');
      }
      await _sb.from('organizations').update({
        'name': name.trim(),
        'owner_upi_id': upiId.trim(),
        'primary_color': primaryHex.trim(),
        'default_notice_days': noticeDays,
        'owner_upi_qr_url': qrUrl,
      }).eq('id', org!.id);
      await loadWorkspace();
    });
  }

  Future<void> manageTeamMember({
    required String action,
    String? memberRole,
    String? fullName,
    String? phone,
    String? email,
    String? password,
    String? assignedPropertyId,
    String? targetUserId,
  }) async {
    await _runGuarded(() async {
      final resp = await _sb.functions.invoke('manage-member', body: {
        'action': action,
        'org_id': org!.id,
        'role': memberRole,
        'full_name': fullName,
        'phone': phone,
        'email': email,
        'password': password,
        'assigned_property_id': assignedPropertyId,
        'target_user_id': targetUserId,
      });
      if (resp.status != 200) {
        final err = (resp.data is Map ? resp.data['error'] : null) ?? 'Action failed';
        throw Exception(err.toString());
      }
      await loadWorkspace();
    });
  }

  /// Updates the PG assigned to an existing team member under Owner `mem_manage` RLS.
  Future<void> reassignMemberProperty({
    required String userId,
    required String memberRole,
    required String propertyId,
  }) async {
    await _runGuarded(() async {
      await _sb
          .from('org_memberships')
          .update({'assigned_property_id': propertyId})
          .eq('org_id', org!.id)
          .eq('user_id', userId)
          .eq('role', memberRole);
      await loadWorkspace();
    });
  }

  Future<void> shareOnWhatsApp({required String phone, required String message}) async {
    final digits = _normalizePhone(phone);
    final target = digits.length == 10 ? '91$digits' : '';
    final encoded = Uri.encodeComponent(message);
    final url = Uri.parse('https://wa.me/$target?text=$encoded');
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  // =========================================================================
  // Computed Queries & Helpers
  // =========================================================================

  List<PgTenancy> activeTenanciesForRoom(String roomId) =>
      tenancies.where((t) => t.roomId == roomId && t.status != 'checked_out').toList();

  PgTenancy? activeTenancyForBed(String bedId) {
    for (final t in tenancies) {
      if (t.bedId == bedId && t.status != 'checked_out') return t;
    }
    return null;
  }

  PgTenancy? tenancyById(String tenancyId) {
    for (final t in tenancies) {
      if (t.id == tenancyId) return t;
    }
    return null;
  }

  PgTenancy? get myTenancy {
    final uid = currentUser?.id;
    for (final t in tenancies) {
      if (t.tenantUserId == uid && t.status != 'checked_out') return t;
    }
    return tenancies.isNotEmpty ? tenancies.first : null;
  }

  String propertyName(String? propertyId) {
    for (final p in properties) {
      if (p.id == propertyId) return p.name;
    }
    return '';
  }

  String roomLabel(String? roomId) {
    for (final r in rooms) {
      if (r.id == roomId) return 'RM ${r.roomNo}';
    }
    return '';
  }

  String bedLabelById(String? bedId) {
    for (final b in beds) {
      if (b.id == bedId) return '${roomLabel(b.roomId)}-${b.bedLabel}';
    }
    return '';
  }

  double get totalCollectedThisMonth =>
      payments.where((p) => p.status == 'verified').fold(0, (s, p) => s + p.amount);

  double get totalPendingRent =>
      invoices.where((i) => i.status != 'paid').fold(0, (s, i) => s + i.balanceDue);

  double get totalExpenses =>
      cashEntries.where((c) => c.entryType == 'expense').fold(0.0, (s, c) => s + c.amount) +
      staffExpenses.fold(0.0, (s, e) => s + e.amount);

  double get estimatedMonthlyVacancyLoss {
    double loss = 0;
    for (final b in beds.where((b) => b.status == 'vacant')) {
      for (final r in rooms) {
        if (r.id == b.roomId) {
          loss += r.defaultRent;
          break;
        }
      }
    }
    return loss;
  }

  double cashInHandForProperty(String? propertyId) {
    final filtered = propertyId == null
        ? cashEntries
        : cashEntries.where((c) => c.propertyId == propertyId);
    double collected = 0;
    double expenses = 0;
    double handedOver = 0;
    for (final e in filtered) {
      if (e.entryType == 'cash_collected') collected += e.amount;
      if (e.entryType == 'expense') expenses += e.amount;
      if (e.entryType == 'handover') handedOver += e.amount;
    }
    return BillingMath.calculateCashInHand(
      cashCollected: collected,
      expenses: expenses,
      handedOver: handedOver,
    );
  }

  Future<void> _runGuarded(Future<void> Function() fn) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      await fn();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
