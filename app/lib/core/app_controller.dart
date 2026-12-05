import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'billing_math.dart';
import 'brand_config.dart';
import 'l10n.dart';
import 'models.dart';

class OfflineQueuedException implements Exception {
  final String message;
  const OfflineQueuedException([this.message = 'Saved offline — will sync automatically once internet returns.']);
  @override
  String toString() => message;
}

class AppController extends ChangeNotifier {
  AppController(this._baseBrand) : brand = _baseBrand;

  final BrandConfig _baseBrand;
  BrandConfig brand;

  AppLang lang = AppLang.en;
  bool loading = false;
  bool busy = false;
  bool isOnline = true;
  bool hasLoadedWorkspaceOnce = false;
  bool syncingOutbox = false;
  String? errorMessage;

  static const _outboxPrefKey = 'nivanta_offline_outbox_v1';
  static const _sessionBackupPrefKey = 'nivanta_session_backup_v1';
  List<Map<String, dynamic>> _outbox = [];
  int get pendingOutboxCount => _outbox.length;
  Timer? _heartbeatTimer;
  StreamSubscription<AuthState>? _authSub;
  bool _explicitSignOut = false;
  bool hasCachedSession = false;
  String? _savedRefreshToken;

  // Session & role
  User? currentUser;
  String userFullName = '';
  String userPhone = '';
  String userRecoveryEmail = '';
  String role = ''; // 'owner', 'caretaker', 'tenant'
  String? assignedPropertyId;
  String? ownerSelectedCarePropertyId;
  bool needsOrgSetup = false;
  bool caretakerUnassigned = false;
  bool ownerGroundOpsMode = false;
  Map<String, dynamic>? whatsappStatus;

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

    final rawOutbox = prefs.getString(_outboxPrefKey);
    if (rawOutbox != null && rawOutbox.isNotEmpty) {
      try {
        _outbox = (jsonDecode(rawOutbox) as List).cast<Map<String, dynamic>>();
      } catch (_) {
        _outbox = [];
      }
    }

    if (!brand.isSupabaseConfigured) {
      notifyListeners();
      return;
    }

    await _restoreSessionBackup();

    _authSub?.cancel();
    _authSub = _sb.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final session = data.session;
      if (session != null) {
        _explicitSignOut = false;
        currentUser = session.user;
        hasCachedSession = true;
        unawaited(_saveSessionBackup(session: session));
        notifyListeners();
      } else if (event == AuthChangeEvent.signedOut) {
        if (_explicitSignOut) {
          currentUser = null;
          hasCachedSession = false;
          notifyListeners();
        } else if (_savedRefreshToken != null && _savedRefreshToken!.isNotEmpty) {
          // Keep user logged in across transient session drops (only Logout clears session)
          hasCachedSession = true;
          unawaited(_ensureFreshSession());
          notifyListeners();
        }
      }
    });

    _startHeartbeat();
    await pingServer();
    await _ensureFreshSession();

    currentUser = _sb.auth.currentUser ?? currentUser;
    if (currentUser != null || hasCachedSession) {
      await loadWorkspace();
      if (isOnline && _outbox.isNotEmpty) {
        await flushOutbox();
      }
    } else {
      notifyListeners();
    }
  }

  Future<void> _restoreSessionBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionBackupPrefKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = (jsonDecode(raw) as Map).cast<String, dynamic>();
      final rt = map['refresh_token'] as String?;
      final uid = map['user_id'] as String?;
      if ((rt != null && rt.isNotEmpty) || (uid != null && uid.isNotEmpty)) {
        _savedRefreshToken = rt;
        hasCachedSession = true;
        if (role.isEmpty) role = (map['role'] ?? '') as String;
        assignedPropertyId ??= map['assigned_property_id'] as String?;
        if (userFullName.isEmpty) userFullName = (map['full_name'] ?? '') as String;
        if (userPhone.isEmpty) userPhone = (map['phone'] ?? '') as String;
        if (userRecoveryEmail.isEmpty) userRecoveryEmail = (map['recovery_email'] ?? '') as String;
      }
    } catch (_) {}
  }

  Future<void> _saveSessionBackup({Session? session}) async {
    if (_explicitSignOut) return;
    final sess = session ?? _sb.auth.currentSession;
    final uid = sess?.user.id ?? currentUser?.id;
    final rt = sess?.refreshToken ?? _savedRefreshToken;
    if (uid == null && (rt == null || rt.isEmpty)) return;
    _savedRefreshToken = rt;
    hasCachedSession = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sessionBackupPrefKey,
      jsonEncode({
        'refresh_token': rt ?? '',
        'user_id': uid ?? '',
        'role': role,
        'org_id': org?.id ?? '',
        'assigned_property_id': assignedPropertyId,
        'full_name': userFullName,
        'phone': userPhone,
        'recovery_email': userRecoveryEmail,
      }),
    );
  }

  bool _isRevokedAuthError(AuthException e) {
    final msg = e.message.toLowerCase();
    return msg.contains('invalid_grant') ||
        msg.contains('refresh_token_not_found') ||
        msg.contains('invalid refresh token') ||
        msg.contains('user_not_found') ||
        msg.contains('user from sub claim in jwt does not exist');
  }

  Future<void> _ensureFreshSession() async {
    if (!brand.isSupabaseConfigured || _explicitSignOut) return;
    try {
      final sess = _sb.auth.currentSession;
      if (sess == null) {
        if (_savedRefreshToken != null && _savedRefreshToken!.isNotEmpty) {
          final res = await _sb.auth.setSession(_savedRefreshToken!);
          if (res.session != null) {
            currentUser = res.user;
            await _saveSessionBackup(session: res.session);
            isOnline = true;
          }
        }
      } else if (sess.isExpired) {
        final res = await _sb.auth.refreshSession();
        if (res.session != null) {
          currentUser = res.user;
          await _saveSessionBackup(session: res.session);
          isOnline = true;
        }
      } else {
        currentUser = sess.user;
        await _saveSessionBackup(session: sess);
      }
    } on AuthException catch (e) {
      if (_isRevokedAuthError(e)) {
        await signOut();
      } else if (_isNetworkError(e)) {
        isOnline = false;
      }
    } catch (e) {
      if (_isNetworkError(e)) {
        isOnline = false;
      }
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _heartbeatTimer?.cancel();
    super.dispose();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 20), (_) async {
      final wasOffline = !isOnline;
      final ok = await pingServer();
      if (ok && (currentUser != null || hasCachedSession)) {
        await _ensureFreshSession();
        if (wasOffline || _outbox.isNotEmpty || !hasLoadedWorkspaceOnce) {
          await flushOutbox();
          if (wasOffline || !hasLoadedWorkspaceOnce) {
            await loadWorkspace(quiet: true);
          }
        }
      }
    });
  }

  Future<void> onAppResumed() async {
    if (!brand.isSupabaseConfigured) return;
    final ok = await pingServer();
    if (ok && (currentUser != null || hasCachedSession)) {
      await _ensureFreshSession();
      await flushOutbox();
      await loadWorkspace(quiet: true);
    }
  }

  Future<bool> pingServer() async {
    if (!brand.isSupabaseConfigured) {
      isOnline = true;
      return true;
    }
    if (kIsWeb) {
      isOnline = true;
      return true;
    }
    try {
      final host = Uri.parse(brand.supabaseUrl).host;
      final res = await InternetAddress.lookup(host).timeout(const Duration(seconds: 4));
      final reachable = res.isNotEmpty && res.first.rawAddress.isNotEmpty;
      if (isOnline != reachable) {
        isOnline = reachable;
        notifyListeners();
      }
      return reachable;
    } catch (_) {
      if (isOnline) {
        isOnline = false;
        notifyListeners();
      }
      return false;
    }
  }

  bool _isNetworkError(Object e) {
    final s = e.toString().toLowerCase();
    return e is SocketException ||
        e is TimeoutException ||
        s.contains('socketexception') ||
        s.contains('failed host lookup') ||
        s.contains('clientexception') ||
        s.contains('connection refused') ||
        s.contains('network is unreachable') ||
        s.contains('timed out');
  }

  Future<void> _saveOutbox() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_outboxPrefKey, jsonEncode(_outbox));
  }

  Future<void> _enqueueOutbox(String type, Map<String, dynamic> payload) async {
    _outbox.add({
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'type': type,
      'payload': payload,
      'createdAt': DateTime.now().toIso8601String(),
    });
    isOnline = false;
    await _saveOutbox();
    notifyListeners();
  }

  Future<void> flushOutbox() async {
    if (syncingOutbox || _outbox.isEmpty || currentUser == null || !brand.isSupabaseConfigured) return;
    syncingOutbox = true;
    notifyListeners();
    try {
      final remaining = <Map<String, dynamic>>[];
      bool hitNetErr = false;
      for (final item in _outbox) {
        if (hitNetErr) {
          remaining.add(item);
          continue;
        }
        final type = item['type'] as String? ?? '';
        final p = (item['payload'] as Map).cast<String, dynamic>();
        try {
          switch (type) {
            case 'complaint_status':
              await _sb.from('complaints').update({
                'status': p['status'],
                'updated_at': DateTime.now().toIso8601String(),
              }).eq('id', p['complaintId']);
              break;
            case 'visitor_status':
              await _sb.from('visitors').update({'status': p['status']}).eq('id', p['visitorId']);
              break;
            case 'add_visitor':
              await _sb.from('visitors').insert(p);
              break;
            case 'add_notice':
              await _sb.from('notices').insert(p);
              break;
            case 'lead_stage':
              await _sb.from('leads').update({'stage': p['stage']}).eq('id', p['leadId']);
              break;
            case 'add_lead':
              await _sb.from('leads').insert(p);
              break;
            case 'cash_entry':
              String url = '';
              final b64 = p['receiptBase64'] as String?;
              if (b64 != null && b64.isNotEmpty) {
                url = await uploadEvidenceBytes('receipts', base64Decode(b64), 'jpg');
              }
              await _sb.from('cash_ledger').insert({
                'org_id': p['org_id'],
                'property_id': p['property_id'],
                'caretaker_user_id': p['caretaker_user_id'],
                'entry_type': p['entry_type'],
                'category': p['category'],
                'amount': p['amount'],
                'description': p['description'],
                'tenancy_id': p['tenancy_id'],
                'receipt_url': url,
                'handover_status': p['handover_status'],
              });
              break;
          }
          isOnline = true;
        } catch (e) {
          if (_isNetworkError(e)) {
            hitNetErr = true;
            isOnline = false;
            remaining.add(item);
          }
          // Non-network server validation errors drop bad queued item cleanly
        }
      }
      _outbox = remaining;
      await _saveOutbox();
      if (_outbox.isEmpty && isOnline) {
        await loadWorkspace(quiet: true);
      }
    } finally {
      syncingOutbox = false;
      notifyListeners();
    }
  }

  String? get activeCarePropertyId {
    if (role == 'caretaker') return assignedPropertyId ?? (properties.isNotEmpty ? properties.first.id : null);
    if (ownerGroundOpsMode) {
      if (ownerSelectedCarePropertyId != null && properties.any((p) => p.id == ownerSelectedCarePropertyId)) {
        return ownerSelectedCarePropertyId;
      }
      return properties.length == 1 ? properties.first.id : null;
    }
    return null;
  }

  void setOwnerCareProperty(String propId) {
    ownerSelectedCarePropertyId = propId;
    notifyListeners();
  }

  void clearOwnerCareProperty() {
    ownerSelectedCarePropertyId = null;
    notifyListeners();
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

  void setOwnerGroundOps(bool enabled, {String? propertyId}) {
    ownerGroundOpsMode = enabled;
    if (!enabled) {
      ownerSelectedCarePropertyId = null;
    } else if (propertyId != null) {
      ownerSelectedCarePropertyId = propertyId;
    } else if (properties.length == 1) {
      ownerSelectedCarePropertyId = properties.first.id;
    } else {
      ownerSelectedCarePropertyId = null;
    }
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
      _explicitSignOut = false;
      final cleanId = identifier.trim();
      if (cleanId.contains('@')) {
        final res = await _sb.auth.signInWithPassword(email: cleanId, password: password);
        currentUser = res.user;
        if (res.session != null) await _saveSessionBackup(session: res.session);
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
        await _saveSessionBackup(session: authRes.session);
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

  Future<bool> updateRecoveryEmail(String email) async {
    bool confirmationSent = false;
    await _runGuarded(() async {
      final clean = email.trim();
      final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(clean);
      if (!valid) {
        throw Exception('Enter a valid email address.');
      }
      final currentAuthEmail = _sb.auth.currentUser?.email?.trim() ?? '';
      if (clean.toLowerCase() != currentAuthEmail.toLowerCase()) {
        try {
          await _sb.auth.updateUser(UserAttributes(email: clean));
          confirmationSent = true;
        } on AuthException catch (e) {
          // Do not block saving recovery_email when auth email change is rate-limited/pending
          if (!e.message.toLowerCase().contains('same')) {
            rethrow;
          }
        }
      }
      await _sb.from('profiles').update({'recovery_email': clean}).eq('user_id', currentUser!.id);
      userRecoveryEmail = clean;
      await _saveSessionBackup();
    });
    return confirmationSent;
  }

  Future<void> changeOwnPassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _runGuarded(() async {
      if (oldPassword.isEmpty) {
        throw Exception('Enter your current password / PIN.');
      }
      if (newPassword.trim().length < 6) {
        throw Exception('New password / PIN must be at least 6 characters.');
      }
      if (oldPassword == newPassword.trim()) {
        throw Exception('New password / PIN must differ from current password.');
      }
      // Verify old password server-side before changing
      final phone = _normalizePhone(userPhone);
      if (phone.length == 10) {
        final resp = await _sb.functions.invoke(
          'auth-phone-login',
          body: {'identifier': phone, 'password': oldPassword},
        );
        if (resp.status != 200) {
          throw Exception('Current password / PIN is incorrect.');
        }
      } else {
        final authEmail = _sb.auth.currentUser?.email ?? '';
        if (authEmail.isEmpty) {
          throw Exception('Cannot verify current account credentials.');
        }
        try {
          await _sb.auth.signInWithPassword(email: authEmail, password: oldPassword);
        } catch (_) {
          throw Exception('Current password / PIN is incorrect.');
        }
      }
      await _sb.auth.updateUser(UserAttributes(password: newPassword.trim()));
    });
  }

  Future<void> signOut() async {
    _explicitSignOut = true;
    hasCachedSession = false;
    _savedRefreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionBackupPrefKey);
    try {
      await _sb.auth.signOut();
    } catch (_) {}
    currentUser = null;
    org = null;
    role = '';
    assignedPropertyId = null;
    ownerSelectedCarePropertyId = null;
    hasLoadedWorkspaceOnce = false;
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
    await _ensureFreshSession();
    final uid = _sb.auth.currentUser?.id ?? currentUser?.id;
    if (uid == null) return;
    currentUser = _sb.auth.currentUser ?? currentUser;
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
        final activeSess = _sb.auth.currentSession;
        if (activeSess != null && !activeSess.isExpired && !hasLoadedWorkspaceOnce) {
          needsOrgSetup = true;
        }
        loading = false;
        notifyListeners();
        return;
      }

      needsOrgSetup = false;
      final targetOrg = brand.targetOrgId.trim();
      Map<String, dynamic> mem;
      if (targetOrg.isNotEmpty) {
        final matched = memRows.where((m) => m['org_id'] == targetOrg).toList();
        if (matched.isEmpty) {
          await signOut();
          errorMessage = 'Account does not belong to ${brand.appName}.';
          loading = false;
          notifyListeners();
          return;
        }
        mem = matched.first as Map<String, dynamic>;
      } else {
        mem = memRows.first as Map<String, dynamic>;
      }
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

        try {
          final wa = await _sb.rpc('get_org_whatsapp_status', params: {'p_org_id': org!.id});
          if (wa is Map) {
            whatsappStatus = Map<String, dynamic>.from(wa);
          }
        } catch (_) {}
      }
      isOnline = true;
      hasLoadedWorkspaceOnce = true;
      await _saveSessionBackup();
    } catch (e) {
      if (_isNetworkError(e)) isOnline = false;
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

  bool _isMissingColumnError(PostgrestException e) {
    final msg = e.message.toLowerCase();
    return e.code == '42703' || e.code == 'PGRST204' || msg.contains('column') || msg.contains('schema cache');
  }

  Future<void> addProperty({
    required String name,
    required String city,
    required String address,
    required double electricityRate,
    int defaultGraceDays = 7,
    int defaultNoticeDays = 30,
    String caretakerPhone = '',
    bool autoPublishMeters = false,
  }) async {
    await _runGuarded(() async {
      final cleanPhone = caretakerPhone.trim().isEmpty ? '' : _normalizePhone(caretakerPhone);
      final core = {
        'org_id': org!.id,
        'name': name.trim(),
        'city': city.trim(),
        'address': address.trim(),
        'electricity_rate': electricityRate,
      };
      try {
        await _sb.from('properties').insert({
          ...core,
          'default_grace_days': defaultGraceDays,
          'default_notice_days': defaultNoticeDays,
          'caretaker_phone': cleanPhone,
          'auto_publish_meters': autoPublishMeters,
        });
      } on PostgrestException catch (e) {
        if (_isMissingColumnError(e)) {
          await _sb.from('properties').insert(core);
          await _sb.from('organizations').update({'default_notice_days': defaultNoticeDays}).eq('id', org!.id);
        } else {
          rethrow;
        }
      }
      await loadWorkspace(quiet: true);
    });
  }

  Future<void> updatePropertySettings({
    required String propertyId,
    required double electricityRate,
    required int defaultGraceDays,
    int? defaultNoticeDays,
    String? caretakerPhone,
    bool? autoPublishMeters,
  }) async {
    await _runGuarded(() async {
      final core = {'electricity_rate': electricityRate};
      final extended = {
        ...core,
        'default_grace_days': defaultGraceDays,
        'default_notice_days': ?defaultNoticeDays,
        if (caretakerPhone != null)
          'caretaker_phone': caretakerPhone.trim().isEmpty ? '' : _normalizePhone(caretakerPhone),
        'auto_publish_meters': ?autoPublishMeters,
      };
      try {
        await _sb.from('properties').update(extended).eq('id', propertyId);
      } on PostgrestException catch (e) {
        if (_isMissingColumnError(e)) {
          await _sb.from('properties').update(core).eq('id', propertyId);
          if (defaultNoticeDays != null) {
            await _sb.from('organizations').update({'default_notice_days': defaultNoticeDays}).eq('id', org!.id);
          }
        } else {
          rethrow;
        }
      }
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

      if (initialPassword != null && initialPassword.trim().isNotEmpty) {
        if (normPhone.length != 10) {
          throw Exception('Enter a valid 10-digit mobile number to create tenant login.');
        }
        if (initialPassword.trim().length < 6) {
          throw Exception('Tenant login PIN/password must be at least 6 characters.');
        }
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
        if (resp.status != 200) {
          final err = (resp.data is Map ? resp.data['error'] : null) ?? 'Could not create tenant app login';
          throw Exception(err.toString());
        }
        if (resp.data is Map) {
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

  /// Creates or links a Tenant's app login for an existing active tenancy (Owner or assigned Caretaker).
  Future<void> enableTenantLogin({
    required PgTenancy tenancy,
    required String password,
    String? email,
  }) async {
    await _runGuarded(() async {
      final normPhone = _normalizePhone(tenancy.tenantPhone);
      if (normPhone.length != 10) {
        throw Exception('Tenant needs a valid 10-digit mobile number.');
      }
      if (password.trim().length < 6) {
        throw Exception('Tenant login PIN/password must be at least 6 characters.');
      }
      final resp = await _sb.functions.invoke('manage-member', body: {
        'action': 'create',
        'org_id': org!.id,
        'role': 'tenant',
        'full_name': tenancy.tenantName,
        'phone': normPhone,
        'email': email?.trim() ?? '',
        'password': password.trim(),
        'assigned_property_id': tenancy.propertyId,
      });
      if (resp.status != 200) {
        final err = (resp.data is Map ? resp.data['error'] : null) ?? 'Could not enable tenant login';
        throw Exception(err.toString());
      }
      await loadWorkspace(quiet: true);
    });
  }

  /// Updates tenant name/phone on tenancy plus Auth email/phone/PIN when a Resident login exists.
  Future<void> updateTenantCredentials({
    required PgTenancy tenancy,
    required String fullName,
    required String phone,
    String? email,
    String? newPassword,
  }) async {
    await _runGuarded(() async {
      final cleanName = fullName.trim();
      final normPhone = _normalizePhone(phone);
      final cleanEmail = email?.trim() ?? '';
      final cleanPass = newPassword?.trim() ?? '';

      if (cleanName.isEmpty) throw Exception('Resident name cannot be empty.');
      if (normPhone.length != 10) throw Exception('Enter a valid 10-digit mobile number.');
      if (cleanPass.isNotEmpty && cleanPass.length < 6) {
        throw Exception('Login PIN / password must be at least 6 characters.');
      }

      await _sb.from('tenancies').update({
        'tenant_name': cleanName,
        'tenant_phone': normPhone,
      }).eq('id', tenancy.id);

      if (tenancy.tenantUserId != null) {
        try {
          final resp = await _sb.functions.invoke('manage-member', body: {
            'action': 'update_credentials',
            'org_id': org!.id,
            'target_user_id': tenancy.tenantUserId,
            'full_name': cleanName,
            'phone': normPhone,
            'email': cleanEmail,
            if (cleanPass.isNotEmpty) 'password': cleanPass,
          });
          if (resp.status != 200) {
            final err = (resp.data is Map ? resp.data['error'] : null) ?? 'Could not update login credentials';
            throw Exception(err.toString());
          }
        } on FunctionException catch (_) {
          // Fallback to existing reset_password action if manage-member hasn't been redeployed yet.
          if (cleanPass.isNotEmpty) {
            final resp = await _sb.functions.invoke('manage-member', body: {
              'action': 'reset_password',
              'org_id': org!.id,
              'target_user_id': tenancy.tenantUserId,
              'password': cleanPass,
            });
            if (resp.status != 200) {
              throw Exception('Contact updated, but PIN reset failed.');
            }
          }
        }
      } else if (cleanPass.isNotEmpty) {
        final resp = await _sb.functions.invoke('manage-member', body: {
          'action': 'create',
          'org_id': org!.id,
          'role': 'tenant',
          'full_name': cleanName,
          'phone': normPhone,
          'email': cleanEmail,
          'password': cleanPass,
          'assigned_property_id': tenancy.propertyId,
        });
        if (resp.status != 200) {
          final err = (resp.data is Map ? resp.data['error'] : null) ?? 'Could not enable tenant login';
          throw Exception(err.toString());
        }
      }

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
      final payload = {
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
      };
      try {
        await _sb.from('leads').insert(payload);
        isOnline = true;
        await loadWorkspace(quiet: true);
      } catch (e) {
        if (_isNetworkError(e)) {
          await _enqueueOutbox('add_lead', payload);
          leads = [
            PgLead(
              id: 'local-${DateTime.now().millisecondsSinceEpoch}',
              orgId: org!.id,
              propertyId: propertyId,
              heldBedId: heldBedId,
              name: name.trim(),
              phone: _normalizePhone(phone),
              source: source,
              stage: stage,
              tokenAmount: tokenAmount,
              notes: '${notes.trim()} (Pending Sync)',
              createdAt: DateTime.now(),
            ),
            ...leads,
          ];
          notifyListeners();
          throw const OfflineQueuedException('Enquiry saved offline — will sync automatically.');
        }
        rethrow;
      }
    });
  }

  Future<void> updateLeadStage(String leadId, String stage) async {
    await _runGuarded(() async {
      final prevLeads = leads;
      leads = leads
          .map((l) => l.id == leadId
              ? PgLead(
                  id: l.id,
                  orgId: l.orgId,
                  propertyId: l.propertyId,
                  heldBedId: l.heldBedId,
                  name: l.name,
                  phone: l.phone,
                  source: l.source,
                  stage: stage,
                  tokenAmount: l.tokenAmount,
                  notes: l.notes,
                  createdAt: l.createdAt,
                )
              : l)
          .toList();
      notifyListeners();
      try {
        await _sb.from('leads').update({'stage': stage}).eq('id', leadId);
        isOnline = true;
        await loadWorkspace(quiet: true);
      } catch (e) {
        if (_isNetworkError(e)) {
          await _enqueueOutbox('lead_stage', {'leadId': leadId, 'stage': stage});
          throw const OfflineQueuedException('Lead stage saved offline — will sync automatically.');
        }
        leads = prevLeads;
        notifyListeners();
        rethrow;
      }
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
      final autoPublish = propertyById(room.propertyId)?.autoPublishMeters ?? false;
      final baseRow = {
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
      };
      try {
        await _sb.from('meter_readings').insert({
          ...baseRow,
          if (autoPublish) 'auto_publish_at': DateTime.now().toUtc().add(const Duration(hours: 1)).toIso8601String(),
        });
      } on PostgrestException catch (e) {
        if (_isMissingColumnError(e)) {
          await _sb.from('meter_readings').insert(baseRow);
        } else {
          rethrow;
        }
      }
      await loadWorkspace();
    });
  }

  Future<void> updatePendingMeterReading({
    required PgMeterReading reading,
    required double currentReading,
    required double ratePerUnit,
    Uint8List? photoBytes,
    bool clearPhoto = false,
  }) async {
    await _runGuarded(() async {
      final split = BillingMath.calculateElectricitySplit(
        previousReading: reading.previousReading,
        currentReading: currentReading,
        ratePerUnit: ratePerUnit,
        occupiedCount: reading.occupiedCount,
      );
      String? updatedPhoto;
      if (photoBytes != null) {
        updatedPhoto = await uploadEvidenceBytes('meters', photoBytes, 'jpg');
      } else if (clearPhoto) {
        updatedPhoto = '';
      }
      try {
        await _sb.rpc('update_pending_meter_reading', params: {
          'p_reading_id': reading.id,
          'p_current_reading': currentReading,
          'p_rate_per_unit': ratePerUnit,
          'p_photo_url': updatedPhoto,
        });
      } on PostgrestException {
        await _sb
            .from('meter_readings')
            .update({
              'current_reading': currentReading,
              'rate_per_unit': ratePerUnit,
              'units': split.units,
              'total_amount': split.totalAmount,
              'per_tenant_share': split.perTenantShare,
              'photo_url': ?updatedPhoto,
            })
            .eq('id', reading.id)
            .eq('status', 'pending_owner');
      }
      await loadWorkspace(quiet: true);
    });
  }

  Future<void> publishMeterReading(String readingId) async {
    await _runGuarded(() async {
      final prevReadings = meterReadings;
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
                  autoPublishAt: m.autoPublishAt,
                  createdAt: m.createdAt,
                )
              : m)
          .toList();
      notifyListeners();
      try {
        await _sb.rpc('publish_meter_reading', params: {'p_reading_id': readingId});
        isOnline = true;
        await loadWorkspace(quiet: true);
        await _notifyMeterBillPublished(readingId);
      } catch (e) {
        // Strict snapshot rollback so offline/failed approvals never leave fake UI state
        meterReadings = prevReadings;
        if (_isNetworkError(e)) isOnline = false;
        notifyListeners();
        rethrow;
      }
    });
  }

  Future<void> _notifyMeterBillPublished(String readingId) async {
    if (org == null) return;
    try {
      await _sb.functions.invoke(
        'whatsapp-notify',
        body: {
          'action': 'send_meter_bill',
          'org_id': org!.id,
          'reading_id': readingId,
        },
      );
    } catch (_) {
      // Non-blocking: bill publishing succeeds even if WhatsApp isn't configured yet for this PG.
    }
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
      final prevPays = payments;
      PgPayment? targetPay;
      for (final p in payments) {
        if (p.id == paymentId) {
          targetPay = p;
          break;
        }
      }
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
        isOnline = true;
        await loadWorkspace(quiet: true);
        if (approve && targetPay != null && targetPay.amount > 5000) {
          await _notifyHighValuePayment(
            amount: targetPay.amount,
            propertyId: targetPay.propertyId,
            tenancyId: targetPay.tenancyId,
            mode: targetPay.mode.toUpperCase(),
            refText: targetPay.utrNumber.isNotEmpty ? targetPay.utrNumber : targetPay.receiptNo,
            paymentRefId: targetPay.id,
          );
        }
      } catch (e) {
        payments = prevPays;
        if (_isNetworkError(e)) isOnline = false;
        notifyListeners();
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
      try {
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
        isOnline = true;
        await loadWorkspace(quiet: true);
        if (entryType == 'cash_collected' && amount > 5000) {
          await _notifyHighValuePayment(
            amount: amount,
            propertyId: propertyId,
            tenancyId: tenancyId,
            mode: 'Cash',
            refText: description.trim().isNotEmpty ? description.trim() : category,
            paymentRefId: 'cash_${DateTime.now().millisecondsSinceEpoch}',
          );
        }
      } catch (e) {
        if (_isNetworkError(e) && org != null && currentUser != null) {
          await _enqueueOutbox('cash_entry', {
            'org_id': org!.id,
            'property_id': propertyId,
            'caretaker_user_id': currentUser!.id,
            'entry_type': entryType,
            'category': category,
            'amount': amount,
            'description': description.trim(),
            'tenancy_id': tenancyId,
            'receiptBase64': (receiptBytes != null && receiptBytes.length <= 160000) ? base64Encode(receiptBytes) : '',
            'handover_status': entryType == 'handover' ? 'received' : 'open',
          });
          cashEntries = [
            PgCashEntry(
              id: 'local-${DateTime.now().millisecondsSinceEpoch}',
              orgId: org!.id,
              propertyId: propertyId,
              entryType: entryType,
              category: category,
              amount: amount,
              description: '${description.trim()} (Pending Sync)',
              receiptUrl: '',
              handoverStatus: entryType == 'handover' ? 'received' : 'open',
              createdAt: DateTime.now(),
            ),
            ...cashEntries,
          ];
          notifyListeners();
          throw const OfflineQueuedException('Saved offline — cash entry will sync automatically when internet returns.');
        }
        rethrow;
      }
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
      final prevComplaints = complaints;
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
        isOnline = true;
        await loadWorkspace(quiet: true);
      } catch (e) {
        if (_isNetworkError(e)) {
          await _enqueueOutbox('complaint_status', {'complaintId': complaintId, 'status': status});
          throw const OfflineQueuedException('Updated locally (offline) — will sync automatically.');
        }
        complaints = prevComplaints;
        notifyListeners();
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
      final payload = {
        'org_id': org!.id,
        'property_id': propertyId,
        'room_id': roomId,
        'tenant_user_id': role == 'tenant' ? currentUser!.id : null,
        'visitor_name': name.trim(),
        'visitor_phone': phone.trim(),
        'purpose': purpose.trim(),
        'status': 'expected',
        'created_by': currentUser!.id,
      };
      try {
        await _sb.from('visitors').insert(payload);
        isOnline = true;
        await loadWorkspace(quiet: true);
      } catch (e) {
        if (_isNetworkError(e)) {
          await _enqueueOutbox('add_visitor', payload);
          visitors = [
            PgVisitor(
              id: 'local-${DateTime.now().millisecondsSinceEpoch}',
              orgId: org!.id,
              propertyId: propertyId,
              visitorName: name.trim(),
              visitorPhone: phone.trim(),
              purpose: '${purpose.trim()} (Pending Sync)',
              status: 'expected',
              expectedAt: DateTime.now(),
            ),
            ...visitors,
          ];
          notifyListeners();
          throw const OfflineQueuedException('Visitor saved offline — will sync automatically.');
        }
        rethrow;
      }
    });
  }

  Future<void> updateVisitorStatus(String visitorId, String status) async {
    await _runGuarded(() async {
      final prevVisitors = visitors;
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
        isOnline = true;
        await loadWorkspace(quiet: true);
      } catch (e) {
        if (_isNetworkError(e)) {
          await _enqueueOutbox('visitor_status', {'visitorId': visitorId, 'status': status});
          throw const OfflineQueuedException('Visitor status saved offline — will sync automatically.');
        }
        visitors = prevVisitors;
        notifyListeners();
        rethrow;
      }
    });
  }

  Future<void> addNotice({required String title, required String body, String? propertyId}) async {
    await _runGuarded(() async {
      final payload = {
        'org_id': org!.id,
        'property_id': propertyId,
        'title': title.trim(),
        'body': body.trim(),
        'created_by': currentUser!.id,
      };
      try {
        await _sb.from('notices').insert(payload);
        isOnline = true;
        await loadWorkspace(quiet: true);
      } catch (e) {
        if (_isNetworkError(e)) {
          await _enqueueOutbox('add_notice', payload);
          notices = [
            PgNotice(
              id: 'local-${DateTime.now().millisecondsSinceEpoch}',
              title: title.trim(),
              body: '${body.trim()} (Pending Sync)',
              createdAt: DateTime.now(),
            ),
            ...notices,
          ];
          notifyListeners();
          throw const OfflineQueuedException('Notice saved offline — will sync automatically.');
        }
        rethrow;
      }
    });
  }

  /// Updates Owner UPI ID & Payment QR without modifying white-label branding or setup defaults.
  Future<void> updateOwnerUpi({
    required String upiId,
    Uint8List? upiQrBytes,
  }) async {
    await _runGuarded(() async {
      String qrUrl = org?.ownerUpiQrUrl ?? '';
      if (upiQrBytes != null) {
        qrUrl = await uploadEvidenceBytes('qr', upiQrBytes, 'png');
      }
      await _sb.from('organizations').update({
        'owner_upi_id': upiId.trim(),
        'owner_upi_qr_url': qrUrl,
      }).eq('id', org!.id);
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

  Future<Map<String, dynamic>> sendBulkRentRemindersViaCloudApi(List<PgInvoice> pending) async {
    if (org == null) throw Exception('Organization not loaded');
    final ids = pending.where((inv) => inv.balanceDue > 0).map((inv) => inv.id).toList();
    if (ids.isEmpty) return {'ok': true, 'sent': 0, 'failed': 0, 'skipped': 0};
    try {
      final resp = await _sb.functions.invoke(
        'whatsapp-notify',
        body: {
          'action': 'remind_pending',
          'org_id': org!.id,
          'invoice_ids': ids,
        },
      );
      final data = resp.data is Map<String, dynamic>
          ? resp.data as Map<String, dynamic>
          : (resp.data is Map ? Map<String, dynamic>.from(resp.data as Map) : <String, dynamic>{});
      if (resp.status >= 400 || data['ok'] == false) {
        throw Exception((data['error'] ?? 'WhatsApp Cloud API request failed (${resp.status})').toString());
      }
      return data;
    } on FunctionException catch (e) {
      if (e.status == 404) {
        throw Exception('WhatsApp Cloud API is not deployed on this PG yet — use individual Send buttons below.');
      }
      final details = e.details;
      final msg = details is Map ? details['error']?.toString() : details?.toString();
      throw Exception((msg != null && msg.isNotEmpty) ? msg : 'WhatsApp Cloud API request failed (${e.status})');
    }
  }

  Future<Map<String, dynamic>> sendOwnerDailySnapshotNow() async {
    if (org == null) throw Exception('Organization not loaded');
    try {
      final resp = await _sb.functions.invoke(
        'whatsapp-notify',
        body: {
          'action': 'daily_snapshot',
          'org_id': org!.id,
          'force': true,
        },
      );
      final data = resp.data is Map<String, dynamic>
          ? resp.data as Map<String, dynamic>
          : (resp.data is Map ? Map<String, dynamic>.from(resp.data as Map) : <String, dynamic>{});
      if (resp.status >= 400 || data['ok'] == false) {
        throw Exception((data['error'] ?? 'Could not send daily WhatsApp summary (${resp.status})').toString());
      }
      return data;
    } on FunctionException catch (e) {
      final details = e.details;
      final msg = details is Map ? details['error']?.toString() : details?.toString();
      throw Exception((msg != null && msg.isNotEmpty) ? msg : 'Could not send daily WhatsApp summary (${e.status})');
    }
  }

  Future<void> _notifyHighValuePayment({
    required double amount,
    required String propertyId,
    String? tenancyId,
    required String mode,
    required String refText,
    required String paymentRefId,
  }) async {
    if (org == null || amount <= 5000) return;
    try {
      final payer = tenancyId != null ? (tenancyById(tenancyId)?.tenantName ?? 'Resident') : 'Resident';
      final propName = propertyName(propertyId);
      await _sb.functions.invoke(
        'whatsapp-notify',
        body: {
          'action': 'payment_alert',
          'org_id': org!.id,
          'amount': amount,
          'payer_name': payer,
          'property_name': propName.isNotEmpty ? propName : brand.appName,
          'mode': mode,
          'ref_text': refText,
          'payment_ref_id': paymentRefId,
        },
      );
    } catch (_) {
      // Non-blocking alert: payment verification/logging succeeds even if WhatsApp isn't configured for this PG.
    }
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

  PgProperty? propertyById(String? propertyId) {
    for (final p in properties) {
      if (p.id == propertyId) return p;
    }
    return null;
  }

  String propertyName(String? propertyId) => propertyById(propertyId)?.name ?? '';

  String propertyCity(String? propertyId) => propertyById(propertyId)?.city ?? '';

  String roomLabel(String? roomId) {
    for (final r in rooms) {
      if (r.id == roomId) return 'Room ${r.roomNo}';
    }
    return '';
  }

  String bedLabelById(String? bedId) {
    for (final b in beds) {
      if (b.id == bedId) return '${roomLabel(b.roomId)} · Bed ${b.bedLabel}';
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

  /// Computes time-scoped financial summary (`this_month`, `last_month`, `yearly`)
  /// plus a 6-month collection trend for the Owner Overview card.
  ({
    double collected,
    double expected,
    double pending,
    double expenses,
    int? deltaPct,
    String periodLabel,
    String compareLabel,
    List<({String label, double collected, double expected, bool isCurrent})> bars,
  }) computeOverviewAnalytics({
    required String scope, // 'this_month' | 'last_month' | 'yearly'
    String? propertyId,
  }) {
    final now = DateTime.now();
    final thisMonthDt = DateTime(now.year, now.month);
    final lastMonthDt = DateTime(now.year, now.month - 1);
    final thisMonthKey = DateFormat('yyyy-MM').format(thisMonthDt);
    final lastMonthKey = DateFormat('yyyy-MM').format(lastMonthDt);
    final yearStr = '${now.year}';
    final prevYearStr = '${now.year - 1}';

    bool matchesProp(String pId) => propertyId == null || pId == propertyId;

    double sumCollectedForMonth(String mKey) => payments
        .where((p) =>
            p.status == 'verified' &&
            matchesProp(p.propertyId) &&
            DateFormat('yyyy-MM').format(p.createdAt.toLocal()) == mKey)
        .fold(0.0, (s, p) => s + p.amount);

    double sumExpectedForMonth(String mKey) => invoices
        .where((inv) => matchesProp(inv.propertyId) && inv.billingMonth == mKey)
        .fold(0.0, (s, inv) => s + inv.totalAmount);

    double sumPendingForMonth(String mKey) => invoices
        .where((inv) => matchesProp(inv.propertyId) && inv.billingMonth == mKey && inv.status != 'paid')
        .fold(0.0, (s, inv) => s + inv.balanceDue);

    double sumExpensesForMonth(String mKey) {
      final staff = staffExpenses
          .where((e) => matchesProp(e.propertyId) && e.expenseMonth == mKey)
          .fold(0.0, (s, e) => s + e.amount);
      final cash = cashEntries
          .where((c) =>
              c.entryType == 'expense' &&
              matchesProp(c.propertyId) &&
              DateFormat('yyyy-MM').format(c.createdAt.toLocal()) == mKey)
          .fold(0.0, (s, c) => s + c.amount);
      return staff + cash;
    }

    double collected = 0;
    double expected = 0;
    double pending = 0;
    double expenses = 0;
    double prevCollected = 0;
    String periodLabel = DateFormat('MMM').format(thisMonthDt);
    String compareLabel = DateFormat('MMM').format(lastMonthDt);

    if (scope == 'last_month') {
      final prev2Key = DateFormat('yyyy-MM').format(DateTime(now.year, now.month - 2));
      collected = sumCollectedForMonth(lastMonthKey);
      expected = sumExpectedForMonth(lastMonthKey);
      pending = sumPendingForMonth(lastMonthKey);
      expenses = sumExpensesForMonth(lastMonthKey);
      prevCollected = sumCollectedForMonth(prev2Key);
      periodLabel = DateFormat('MMM').format(lastMonthDt);
      compareLabel = DateFormat('MMM').format(DateTime(now.year, now.month - 2));
    } else if (scope == 'yearly') {
      collected = payments
          .where((p) =>
              p.status == 'verified' && matchesProp(p.propertyId) && p.createdAt.toLocal().year == now.year)
          .fold(0.0, (s, p) => s + p.amount);
      expected = invoices
          .where((inv) => matchesProp(inv.propertyId) && inv.billingMonth.startsWith('$yearStr-'))
          .fold(0.0, (s, inv) => s + inv.totalAmount);
      pending = invoices
          .where((inv) =>
              matchesProp(inv.propertyId) && inv.billingMonth.startsWith('$yearStr-') && inv.status != 'paid')
          .fold(0.0, (s, inv) => s + inv.balanceDue);
      final staffY = staffExpenses
          .where((e) => matchesProp(e.propertyId) && e.expenseMonth.startsWith('$yearStr-'))
          .fold(0.0, (s, e) => s + e.amount);
      final cashY = cashEntries
          .where((c) =>
              c.entryType == 'expense' &&
              matchesProp(c.propertyId) &&
              c.createdAt.toLocal().year == now.year)
          .fold(0.0, (s, c) => s + c.amount);
      expenses = staffY + cashY;
      prevCollected = payments
          .where((p) =>
              p.status == 'verified' && matchesProp(p.propertyId) && p.createdAt.toLocal().year == now.year - 1)
          .fold(0.0, (s, p) => s + p.amount);
      periodLabel = yearStr;
      compareLabel = prevYearStr;
    } else {
      collected = sumCollectedForMonth(thisMonthKey);
      expected = sumExpectedForMonth(thisMonthKey);
      pending = sumPendingForMonth(thisMonthKey);
      expenses = sumExpensesForMonth(thisMonthKey);
      prevCollected = sumCollectedForMonth(lastMonthKey);
      periodLabel = DateFormat('MMM').format(thisMonthDt);
      compareLabel = DateFormat('MMM').format(lastMonthDt);
    }

    // If current month has invoices without verified payments or unbilled active rent, ensure expected >= collected+pending
    if (expected < collected + pending) expected = collected + pending;

    final int? deltaPct = prevCollected > 0
        ? (((collected - prevCollected) / prevCollected) * 100).round()
        : null;

    final bars = <({String label, double collected, double expected, bool isCurrent})>[];
    for (int i = 5; i >= 0; i--) {
      final dt = DateTime(now.year, now.month - i);
      final k = DateFormat('yyyy-MM').format(dt);
      bars.add((
        label: DateFormat('MMM').format(dt),
        collected: sumCollectedForMonth(k),
        expected: sumExpectedForMonth(k),
        isCurrent: scope == 'last_month' ? i == 1 : i == 0,
      ));
    }

    return (
      collected: collected,
      expected: expected,
      pending: pending,
      expenses: expenses,
      deltaPct: deltaPct,
      periodLabel: periodLabel,
      compareLabel: compareLabel,
      bars: bars,
    );
  }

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
