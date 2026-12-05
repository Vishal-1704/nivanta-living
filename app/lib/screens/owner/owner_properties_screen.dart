import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/billing_math.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/pg_setup_sheets.dart';
import 'residents_directory_screen.dart';
import 'tenant_profile_screen.dart';

class OwnerPropertiesScreen extends StatefulWidget {
  final AppController ctrl;
  final ValueNotifier<String?>? drillPropertyNotifier;
  const OwnerPropertiesScreen({
    super.key,
    required this.ctrl,
    this.drillPropertyNotifier,
  });

  @override
  State<OwnerPropertiesScreen> createState() => _OwnerPropertiesScreenState();
}

class _OwnerPropertiesScreenState extends State<OwnerPropertiesScreen> {
  String? _localDrillPropertyId;
  int? _selectedFloor;
  String _bedFilter = 'all';
  String _searchQuery = '';
  String _portfolioSearch = '';
  bool _compactMatrix = true;

  String? get _drillPropertyId =>
      widget.drillPropertyNotifier != null ? widget.drillPropertyNotifier!.value : _localDrillPropertyId;

  void _setDrillPropertyId(String? id) {
    if (widget.drillPropertyNotifier != null) {
      widget.drillPropertyNotifier!.value = id;
    } else {
      _localDrillPropertyId = id;
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.drillPropertyNotifier?.addListener(_onDrillChanged);
  }

  @override
  void didUpdateWidget(covariant OwnerPropertiesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drillPropertyNotifier != widget.drillPropertyNotifier) {
      oldWidget.drillPropertyNotifier?.removeListener(_onDrillChanged);
      widget.drillPropertyNotifier?.addListener(_onDrillChanged);
    }
  }

  @override
  void dispose() {
    widget.drillPropertyNotifier?.removeListener(_onDrillChanged);
    super.dispose();
  }

  void _onDrillChanged() {
    if (mounted) setState(() {});
  }

  String _floorLabel(int fl) {
    if (fl == 0) return 'Ground';
    if (fl == 1) return '1st Floor';
    if (fl == 2) return '2nd Floor';
    if (fl == 3) return '3rd Floor';
    return '${fl}th Floor';
  }

  void _openFilterSheet(BuildContext context) {
    String tempBed = _bedFilter;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Filter Rooms', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    TextButton(
                      onPressed: () => setS(() => tempBed = 'all'),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Room / Bed Availability',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in [
                      ('all', 'All Rooms'),
                      ('vacant', 'Has Vacant Bed'),
                      ('occupied', 'Occupied'),
                      ('notice', 'On Notice'),
                    ])
                      ChoiceChip(
                        label: Text(f.$2),
                        selected: tempBed == f.$1,
                        onSelected: (_) => setS(() => tempBed = f.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() => _bedFilter = tempBed);
                  },
                  child: const Text('Apply Filter'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBedCard(PgRoom r, PgBed b, double cardW, Set<String> heldBedIds, Color primary, {VoidCallback? onBeforeTap}) {
    final c = widget.ctrl;
    final ten = c.activeTenancyForBed(b.id);
    final isOcc = ten != null;
    final isNotice = b.status == 'notice';
    final isHold = !isOcc && heldBedIds.contains(b.id);

    final Color bg = isNotice
        ? AppTheme.warningBg
        : (isHold ? AppTheme.infoBg : (isOcc ? AppTheme.successBg : AppTheme.daylightCanvas));
    final Color border = isNotice
        ? AppTheme.warningBorder
        : (isHold ? AppTheme.infoBorder : (isOcc ? AppTheme.successBorder : AppTheme.surfaceBorder));
    final Color pillCol = isNotice
        ? AppTheme.warning
        : (isHold ? AppTheme.info : (isOcc ? AppTheme.success : AppTheme.textSecondary));
    final String statusTxt = isNotice ? 'Notice' : (isHold ? 'Token Hold' : (isOcc ? 'Occupied' : 'Vacant'));

    return InkWell(
      onTap: () {
        onBeforeTap?.call();
        if (isOcc) {
          _openTenantInspectorSheet(ten);
        } else {
          _openCheckInSheet(r, b);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: cardW,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Bed ${b.bedLabel}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                StatusPill(text: statusTxt, color: pillCol),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isOcc ? ten.tenantName : '+ Tap to Check-in',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isOcc ? AppTheme.textPrimary : primary,
              ),
            ),
            Text(
              isOcc
                  ? '${inrFormat.format(ten.monthlyRent)} · ${ten.billingCycle == 'first_to_first' ? '1st-1st' : 'Join'}'
                  : '${inrFormat.format(r.defaultRent)}/mo',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openRoomBedsSheet(PgRoom r, Set<String> heldBedIds) {
    final c = widget.ctrl;
    final primary = c.brand.primaryColor;
    final rBeds = c.beds.where((b) => b.roomId == r.id).toList();
    final occCount = rBeds.where((b) => c.activeTenancyForBed(b.id) != null || b.status == 'occupied').length;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Room ${r.roomNo} · Floor ${r.floorNo}',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      Text(
                        '${c.propertyName(r.propertyId)} · Last meter ${r.lastMeterReading.toStringAsFixed(0)} kWh',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  text: '$occCount/${rBeds.length} Occupied',
                  color: occCount < rBeds.length ? primary : AppTheme.success,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (rBeds.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No beds configured in this room yet.', style: TextStyle(color: AppTheme.textSecondary)),
              )
            else
              LayoutBuilder(
                builder: (_, constraints) {
                  final cardW = rBeds.length == 1 ? constraints.maxWidth : (constraints.maxWidth - 8) / 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: rBeds
                        .map((b) => _buildBedCard(r, b, cardW, heldBedIds, primary, onBeforeTap: () => Navigator.pop(ctx)))
                        .toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openCheckInSheet(PgRoom room, PgBed bed) {
    final c = widget.ctrl;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final rentCtrl = TextEditingController(text: room.defaultRent.toStringAsFixed(0));
    final depCtrl = TextEditingController(text: room.defaultRent.toStringAsFixed(0));
    final pgGrace = c.graceDaysForProperty(bed.propertyId);
    String cycle = 'first_to_first';
    DateTime joinDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${c.t('checkin_tenant')} · RM ${room.roomNo}-${bed.bedLabel}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t('full_name'))),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: c.t('phone_10')),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: passCtrl,
                    decoration: const InputDecoration(labelText: 'Tenant Login PIN/Password (Optional, min 6)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailCtrl,
                    decoration: InputDecoration(labelText: c.t('email_optional')),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: rentCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: c.t('monthly_rent')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: depCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: c.t('security_deposit')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: joinDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) setS(() => joinDate = picked);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Move-In / Joining Date (Editable for past joiners)',
                        suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(DateFormat('dd MMM yyyy').format(joinDate), style: const TextStyle(fontSize: 14)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Billing Cycle',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('1st – 1st (Calendar)', style: TextStyle(fontSize: 12)),
                        selected: cycle == 'first_to_first',
                        onSelected: (_) => setS(() => cycle = 'first_to_first'),
                      ),
                      ChoiceChip(
                        label: const Text('Join-to-Join Date', style: TextStyle(fontSize: 12)),
                        selected: cycle == 'join_date',
                        onSelected: (_) => setS(() => cycle = 'join_date'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.daylightCanvas,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.surfaceBorder),
                    ),
                    child: Text(
                      BillingMath.cycleSummary(joinDate: joinDate, billingCycle: cycle, graceDays: pgGrace),
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      Navigator.pop(ctx);
                      try {
                        await c.checkInTenant(
                          bed: bed,
                          tenantName: nameCtrl.text,
                          tenantPhone: phoneCtrl.text,
                          monthlyRent: double.tryParse(rentCtrl.text) ?? room.defaultRent,
                          securityDeposit: double.tryParse(depCtrl.text) ?? room.defaultRent,
                          billingCycle: cycle,
                          graceDays: pgGrace,
                          joinDate: joinDate,
                          initialPassword: passCtrl.text,
                          tenantEmail: emailCtrl.text,
                        );
                        if (mounted) showSnack(context, 'Tenant checked in!');
                      } catch (e) {
                        if (mounted) showSnack(context, e.toString(), isError: true);
                      }
                    },
                    child: Text('${c.t('checkin_tenant')} →'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openEnableTenantLoginSheet(PgTenancy ten) {
    final c = widget.ctrl;
    final pinCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Enable App Login · ${ten.tenantName}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'Mobile Login ID: ${ten.tenantPhone} · ${c.propertyName(ten.propertyId)}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pinCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Set Tenant Login PIN / Password (min 6 chars)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: c.t('email_optional')),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final pin = pinCtrl.text.trim();
                    if (pin.length < 6) {
                      showSnack(ctx, 'Enter at least 6 characters for PIN/password.', isError: true);
                      return;
                    }
                    Navigator.pop(ctx);
                    try {
                      await c.enableTenantLogin(tenancy: ten, password: pin, email: emailCtrl.text);
                      if (mounted) {
                        showSnack(context, 'Tenant app login created & linked!');
                        c.shareOnWhatsApp(
                          phone: ten.tenantPhone,
                          message:
                              'Namaste ${ten.tenantName}, your ${c.brand.appName} Resident App login is ready.\nMobile: ${ten.tenantPhone}\nPIN: $pin\nSign in to view rent, meter photos & UPI receipts.',
                        );
                      }
                    } catch (e) {
                      if (mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                    }
                  },
                  child: const Text('Create Login & Share on WhatsApp'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openTenantInspectorSheet(PgTenancy ten) {
    final c = widget.ctrl;
    final rentCtrl = TextEditingController(text: ten.monthlyRent.toStringAsFixed(0));
    final pgGrace = c.graceDaysForProperty(ten.propertyId);
    String cycle = ten.billingCycle;
    DateTime joinDate = ten.joinDate;
    final vacantBeds = c.beds.where((b) => b.status == 'vacant').toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(ten.tenantName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      StatusPill(text: 'Deposit ${inrFormat.format(ten.securityDeposit)}', color: AppTheme.success),
                    ],
                  ),
                  Text('Phone: ${ten.tenantPhone} · ${c.bedLabelById(ten.bedId)}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusPill(
                      text: ten.tenantUserId != null ? 'Resident App Login: Active ✓' : 'Resident App Login: Not Enabled',
                      color: ten.tenantUserId != null ? AppTheme.success : AppTheme.warning,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TenantProfileScreen(
                            ctrl: c,
                            tenancy: ten,
                            onEnableLogin: ten.tenantUserId == null ? () => _openEnableTenantLoginSheet(ten) : null,
                            onTransferBed: vacantBeds.isNotEmpty
                                ? () {
                                    Navigator.pop(context);
                                    _openTransferSheet(ten, vacantBeds);
                                  }
                                : null,
                            onSettleDeposit: () {
                              Navigator.pop(context);
                              _openSettlementSheet(ten);
                            },
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_search_rounded, size: 18),
                    label: const Text('Full Profile, KYC Docs & Ledger →'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: rentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: c.t('monthly_rent')),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: joinDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) setS(() => joinDate = picked);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Joining Date',
                        suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(DateFormat('dd MMM yyyy').format(joinDate), style: const TextStyle(fontSize: 14)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Billing Cycle',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('1st – 1st (Calendar)', style: TextStyle(fontSize: 12)),
                        selected: cycle == 'first_to_first',
                        onSelected: (_) => setS(() => cycle = 'first_to_first'),
                      ),
                      ChoiceChip(
                        label: const Text('Join-to-Join Date', style: TextStyle(fontSize: 12)),
                        selected: cycle == 'join_date',
                        onSelected: (_) => setS(() => cycle = 'join_date'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.daylightCanvas,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.surfaceBorder),
                    ),
                    child: Text(
                      BillingMath.cycleSummary(joinDate: joinDate, billingCycle: cycle, graceDays: pgGrace),
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (ten.tenantUserId == null)
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openEnableTenantLoginSheet(ten);
                          },
                          icon: const Icon(Icons.key_rounded, size: 16),
                          label: const Text('Enable App Login'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () {
                          c.shareOnWhatsApp(
                            phone: ten.tenantPhone,
                            message:
                                'Namaste ${ten.tenantName}, your monthly PG dues at ${c.brand.appName} (${c.bedLabelById(ten.bedId)}) are ready in the app. Please pay via Owner UPI ${c.org?.ownerUpiId ?? ''} and submit your 12-digit UTR.',
                          );
                        },
                        icon: const WhatsAppIcon(size: 16, color: AppTheme.success),
                        label: Text(c.t('share_whatsapp')),
                      ),
                      if (vacantBeds.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openTransferSheet(ten, vacantBeds);
                          },
                          icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                          label: Text(c.t('room_transfer')),
                        ),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openSettlementSheet(ten);
                        },
                        icon: const Icon(Icons.account_balance_rounded, size: 16, color: AppTheme.danger),
                        label: Text(c.t('deposit_settlement')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await c.updateTenantRules(
                        tenancyId: ten.id,
                        billingCycle: cycle,
                        monthlyRent: double.tryParse(rentCtrl.text) ?? ten.monthlyRent,
                        graceDays: pgGrace,
                        joinDate: joinDate,
                      );
                    },
                    child: Text(c.t('save_changes')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openTransferSheet(PgTenancy ten, List<PgBed> vacantBeds) {
    final c = widget.ctrl;
    PgBed targetBed = vacantBeds.first;
    final newRentCtrl = TextEditingController(text: ten.monthlyRent.toStringAsFixed(0));
    final meterCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController(text: 'Room upgrade / transfer');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${c.t('room_transfer')} · ${ten.tenantName}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              SheetPickerField(
                label: 'New Vacant Bed',
                valueText: c.bedLabelById(targetBed.id),
                onTap: () => showInSheetOptionPicker<PgBed>(
                  ctx,
                  title: 'Select New Vacant Bed',
                  selectedValue: targetBed,
                  options: vacantBeds
                      .map((b) => PickerOption<PgBed>(value: b, label: c.bedLabelById(b.id)))
                      .toList(),
                  onSelected: (v) => setS(() => targetBed = v),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newRentCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: c.t('monthly_rent')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: meterCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Current Meter Snapshot (kWh)'),
              ),
              const SizedBox(height: 10),
              TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason')),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await c.requestRoomTransfer(
                    tenancy: ten,
                    toBed: targetBed,
                    newMonthlyRent: double.tryParse(newRentCtrl.text) ?? ten.monthlyRent,
                    meterSnapshot: double.tryParse(meterCtrl.text) ?? 0,
                    reason: reasonCtrl.text,
                  );
                  if (mounted) showSnack(context, 'Transfer request created (Approve in Triage Deck)');
                },
                child: Text('${c.t('room_transfer')} →'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettlementSheet(PgTenancy ten) {
    final c = widget.ctrl;
    final rentDueCtrl = TextEditingController(text: '0');
    final elecDueCtrl = TextEditingController(text: '0');
    final dedCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController(text: 'Clean checkout');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final rDue = double.tryParse(rentDueCtrl.text) ?? 0;
          final eDue = double.tryParse(elecDueCtrl.text) ?? 0;
          final ded = double.tryParse(dedCtrl.text) ?? 0;
          final net = (ten.securityDeposit - rDue - eDue - ded).clamp(0, double.infinity);

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('${c.t('deposit_settlement')} · ${ten.tenantName}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text('Deposit Held: ${inrFormat.format(ten.securityDeposit)}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.success)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: rentDueCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(labelText: 'Final Pro-Rata Rent Due (₹)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: elecDueCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(labelText: 'Final Sub-Meter Share Due (₹)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: dedCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(labelText: 'Damage / Notice Deduction (₹)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Settlement Note')),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.stoneCanvas,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Net Refund Payable:', style: TextStyle(fontWeight: FontWeight.w800)),
                        Text(
                          inrFormat.format(net),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.success),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await c.proposeDepositSettlement(
                        tenancy: ten,
                        finalRentDue: rDue,
                        finalElectricityDue: eDue,
                        deductions: ded,
                        deductionReason: reasonCtrl.text,
                      );
                      if (mounted) showSnack(context, 'Settlement queued in Triage Deck!');
                    },
                    child: const Text('Queue Final Settlement →'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPgPortfolio(AppController c, Color primary) {
    final q = _portfolioSearch.trim().toLowerCase();
    final matchedProps = c.properties.where((p) {
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) || p.city.toLowerCase().contains(q) || p.address.toLowerCase().contains(q);
    }).toList();

    final matchedTenants = q.isEmpty
        ? const <PgTenancy>[]
        : c.tenancies
            .where((t) =>
                t.status != 'checked_out' &&
                (t.tenantName.toLowerCase().contains(q) ||
                    t.tenantPhone.toLowerCase().contains(q) ||
                    c.bedLabelById(t.bedId).toLowerCase().contains(q)))
            .take(8)
            .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _portfolioSearch = v),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                    hintText: 'Search PG, resident name, or room #...',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Add New PG Property',
                onPressed: () => showAddPropertySheet(context, c),
                icon: Icon(Icons.add_business_outlined, color: primary),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            children: [
              const Text(
                'Select a PG to manage Rooms, Residents & Leads',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              ...matchedProps.map((p) {
                final pRooms = c.rooms.where((r) => r.propertyId == p.id).length;
                final pBeds = c.beds.where((b) => b.propertyId == p.id).toList();
                final pOcc = pBeds.where((b) => b.status == 'occupied').length;
                final pVacant = pBeds.length - pOcc;
                final pDue = c.invoices
                    .where((inv) => inv.propertyId == p.id)
                    .fold<double>(0, (s, inv) => s + inv.balanceDue);
                final pRes = c.tenancies.where((t) => t.propertyId == p.id && t.status != 'checked_out').length;
                final pLeads = c.leads.where((l) => l.propertyId == p.id).length;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        _selectedFloor = null;
                        _searchQuery = '';
                        _bedFilter = 'all';
                        _setDrillPropertyId(p.id);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.apartment_rounded, color: primary, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                      Text(
                                        '${p.city} · $pRooms Rooms · $pRes Residents',
                                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusPill(
                                  text: '$pOcc/${pBeds.length} Occupied',
                                  color: AppTheme.success,
                                ),
                                StatusPill(
                                  text: '$pVacant Vacant',
                                  color: pVacant > 0 ? primary : AppTheme.textSecondary,
                                ),
                                StatusPill(
                                  text: pDue > 0 ? 'Due ${inrFormat.format(pDue)}' : 'Rent Paid',
                                  color: pDue > 0 ? AppTheme.danger : AppTheme.success,
                                ),
                                if (pLeads > 0) StatusPill(text: '$pLeads Leads', color: AppTheme.info),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              if (matchedTenants.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Matching Residents Across PGs',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                ...matchedTenants.map((t) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => TenantProfileScreen(ctrl: c, tenancy: t)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.tenantName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${c.propertyName(t.propertyId)} · ${c.bedLabelById(t.bedId)} · ${t.tenantPhone}',
                                        style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )),
              ],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final primary = c.brand.primaryColor;

    // Hierarchy Level 1: If multi-PG and not drilled into a specific PG, show clean PG Cards first.
    if (c.properties.length > 1 && (_drillPropertyId == null || !c.properties.any((p) => p.id == _drillPropertyId))) {
      return _buildPgPortfolio(c, primary);
    }

    final PgProperty? activeProp = c.properties.isEmpty
        ? null
        : (_drillPropertyId != null ? (c.propertyById(_drillPropertyId) ?? c.properties.first) : c.properties.first);

    final propRooms = activeProp == null
        ? c.rooms
        : c.rooms.where((r) => r.propertyId == activeProp.id).toList();
    final propBedCount = activeProp == null
        ? c.beds.length
        : c.beds.where((b) => b.propertyId == activeProp.id).length;
    final propResCount = activeProp == null
        ? c.tenancies.where((t) => t.status != 'checked_out').length
        : c.tenancies.where((t) => t.propertyId == activeProp.id && t.status != 'checked_out').length;
    final propLeads = activeProp == null
        ? c.leads
        : c.leads.where((l) => l.propertyId == activeProp.id).toList();

    final floors = propRooms.map((r) => r.floorNo).toSet().toList()..sort();
    final heldBedIds = c.leads.where((l) => l.stage == 'token_hold' && l.heldBedId != null).map((l) => l.heldBedId!).toSet();
    final q = _searchQuery.trim().toLowerCase();
    final activeFilters = (_bedFilter != 'all' ? 1 : 0);

    final filteredRooms = propRooms.where((r) {
      if (_selectedFloor != null && r.floorNo != _selectedFloor) return false;
      final rBeds = c.beds.where((b) => b.roomId == r.id);
      if (q.isNotEmpty) {
        final prop = c.propertyById(r.propertyId);
        final roomMatch = r.roomNo.toLowerCase().contains(q) ||
            (prop?.name.toLowerCase().contains(q) ?? false) ||
            (prop?.city.toLowerCase().contains(q) ?? false);
        final tenMatch = rBeds.any((b) => (c.activeTenancyForBed(b.id)?.tenantName.toLowerCase().contains(q) ?? false));
        if (!roomMatch && !tenMatch) return false;
      }
      if (_bedFilter == 'vacant') return rBeds.any((b) => c.activeTenancyForBed(b.id) == null && b.status != 'occupied');
      if (_bedFilter == 'occupied') return rBeds.any((b) => c.activeTenancyForBed(b.id) != null || b.status == 'occupied');
      if (_bedFilter == 'notice') return rBeds.any((b) => b.status == 'notice');
      return true;
    }).toList();




    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          if (c.properties.length > 1 && activeProp != null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(8, 6, 12, 2),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _setDrillPropertyId(null),
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: const Text('All PGs', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                  Expanded(
                    child: Text(
                      '${activeProp.name} · ${activeProp.city}',
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          TabBar(
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12.5),
            tabs: [
              Tab(text: 'Rooms ($propBedCount)'),
              Tab(text: 'Residents ($propResCount)'),
              Tab(text: 'Leads (${propLeads.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                // TAB 1: ROOMS & BEDS (30-room/floor ready matrix + Filter sheet)
                if (c.properties.isEmpty || c.rooms.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.meeting_room_outlined, size: 40, color: primary),
                              const SizedBox(height: 10),
                              Text(
                                c.properties.isEmpty ? 'Add Your First PG Property' : 'Add Rooms to Get Started',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Once set up, add or manage properties and rooms anytime under Manage -> Properties & Rooms Setup.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: () => c.properties.isEmpty
                                    ? showAddPropertySheet(context, c)
                                    : showAddRoomSheet(context, c),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(c.properties.isEmpty ? 'Add Property' : 'Add Room'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                onChanged: (v) => setState(() => _searchQuery = v),
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                                  hintText: 'Search room # or tenant...',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Badge(
                              isLabelVisible: activeFilters > 0,
                              label: Text('$activeFilters'),
                              child: IconButton.outlined(
                                tooltip: 'Filter Property & Availability',
                                onPressed: () => _openFilterSheet(context),
                                icon: Icon(
                                  Icons.tune_rounded,
                                  color: activeFilters > 0 ? primary : AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton.outlined(
                              tooltip: _compactMatrix ? 'Expanded Bed Cards' : 'Compact 30-Room Grid',
                              onPressed: () => setState(() => _compactMatrix = !_compactMatrix),
                              icon: Icon(_compactMatrix ? Icons.view_agenda_outlined : Icons.grid_view_rounded),
                            ),
                          ],
                        ),
                      ),
                      if (floors.isNotEmpty)
                        SizedBox(
                          height: 44,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            children: [
                              ChoiceChip(
                                label: Text(
                                  'All (${propRooms.length})',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                selected: _selectedFloor == null,
                                onSelected: (_) => setState(() => _selectedFloor = null),
                              ),
                              const SizedBox(width: 6),
                              ...floors.map((fl) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(_floorLabel(fl), style: const TextStyle(fontSize: 12)),
                                    selected: _selectedFloor == fl,
                                    onSelected: (_) => setState(() => _selectedFloor = fl),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      // Active non-default filter summary banner (compact single line)
                      if (activeFilters > 0)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Status: ${_bedFilter[0].toUpperCase()}${_bedFilter.substring(1)}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: primary),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => setState(() => _bedFilter = 'all'),
                                child: const Text('Clear', style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
                              ),
                            ],
                          ),
                        ),
                      // Room Matrix (sorted naturally & grouped by Property + Floor) OR Detailed Cards
                      Expanded(
                        child: filteredRooms.isEmpty
                            ? const Center(
                                child: Text('No rooms match your filter.', style: TextStyle(color: AppTheme.textSecondary)),
                              )
                            : Builder(
                                builder: (_) {
                                  int roomNumVal(String s) {
                                    final m = RegExp(r'\d+').firstMatch(s);
                                    return m != null ? (int.tryParse(m.group(0)!) ?? 999999) : 999999;
                                  }

                                  final propOrder = {
                                    for (var i = 0; i < c.properties.length; i++) c.properties[i].id: i,
                                  };
                                  final sorted = List<PgRoom>.from(filteredRooms)
                                    ..sort((a, b) {
                                      final pa = propOrder[a.propertyId] ?? 999;
                                      final pb = propOrder[b.propertyId] ?? 999;
                                      if (pa != pb) return pa.compareTo(pb);
                                      if (a.floorNo != b.floorNo) return a.floorNo.compareTo(b.floorNo);
                                      final na = roomNumVal(a.roomNo);
                                      final nb = roomNumVal(b.roomNo);
                                      if (na != nb) return na.compareTo(nb);
                                      return a.roomNo.compareTo(b.roomNo);
                                    });

                                  final grouped = <String, List<PgRoom>>{};
                                  for (final r in sorted) {
                                    final key = '${r.propertyId}::${r.floorNo}';
                                    grouped.putIfAbsent(key, () => []).add(r);
                                  }
                                  final sections = grouped.values.toList();

                                  return ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                                    itemCount: sections.length,
                                    itemBuilder: (_, secIdx) {
                                      final secRooms = sections[secIdx];
                                      final first = secRooms.first;
                                      final secRoomIds = secRooms.map((r) => r.id).toSet();
                                      final secBeds = c.beds.where((b) => secRoomIds.contains(b.roomId)).toList();
                                      final secFree = secBeds
                                          .where((b) => c.activeTenancyForBed(b.id) == null && b.status != 'occupied')
                                          .length;

                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (secIdx > 0) const Divider(height: 22, color: AppTheme.surfaceBorder),
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: 8, top: 2),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${c.propertyName(first.propertyId)} · ${_floorLabel(first.floorNo)}',
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppTheme.textSecondary,
                                                    ),
                                                  ),
                                                ),
                                                StatusPill(
                                                  text: secFree > 0 ? '$secFree Free / ${secBeds.length}' : 'Full',
                                                  color: secFree > 0 ? primary : AppTheme.success,
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (_compactMatrix)
                                            GridView.builder(
                                              shrinkWrap: true,
                                              physics: const NeverScrollableScrollPhysics(),
                                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: 3,
                                                crossAxisSpacing: 8,
                                                mainAxisSpacing: 8,
                                                childAspectRatio: 1.08,
                                              ),
                                              itemCount: secRooms.length,
                                              itemBuilder: (_, i) {
                                                final r = secRooms[i];
                                                final rBeds = c.beds.where((b) => b.roomId == r.id).toList();
                                                final freeCount = rBeds
                                                    .where((b) => c.activeTenancyForBed(b.id) == null && b.status != 'occupied')
                                                    .length;
                                                final hasNotice = rBeds.any((b) => b.status == 'notice');
                                                final Color badgeCol = hasNotice
                                                    ? AppTheme.warning
                                                    : (freeCount > 0 ? primary : AppTheme.success);
                                                final String badgeTxt = hasNotice
                                                    ? 'Notice'
                                                    : (freeCount > 0 ? '$freeCount Free' : 'Full');

                                                return InkWell(
                                                  onTap: () => _openRoomBedsSheet(r, heldBedIds),
                                                  borderRadius: BorderRadius.circular(14),
                                                  child: Container(
                                                    padding: const EdgeInsets.all(10),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      borderRadius: BorderRadius.circular(14),
                                                      border: Border.all(
                                                        color: freeCount > 0
                                                            ? primary.withValues(alpha: 0.35)
                                                            : AppTheme.surfaceBorder,
                                                      ),
                                                    ),
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Row(
                                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                          children: [
                                                            Flexible(
                                                              child: Text(
                                                                r.roomNo,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: const TextStyle(
                                                                  fontSize: 15,
                                                                  fontWeight: FontWeight.w700,
                                                                  color: AppTheme.textPrimary,
                                                                ),
                                                              ),
                                                            ),
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                                              decoration: BoxDecoration(
                                                                color: badgeCol.withValues(alpha: 0.12),
                                                                borderRadius: BorderRadius.circular(6),
                                                              ),
                                                              child: Text(
                                                                badgeTxt,
                                                                style: TextStyle(
                                                                  fontSize: 9.5,
                                                                  fontWeight: FontWeight.w600,
                                                                  color: badgeCol,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        Wrap(
                                                          spacing: 4,
                                                          runSpacing: 4,
                                                          children: rBeds.map((b) {
                                                            final ten = c.activeTenancyForBed(b.id);
                                                            final isOcc = ten != null;
                                                            final isNotice = b.status == 'notice';
                                                            final isHold = !isOcc && heldBedIds.contains(b.id);
                                                            final dotCol = isNotice
                                                                ? AppTheme.warning
                                                                : (isHold
                                                                    ? AppTheme.info
                                                                    : (isOcc ? AppTheme.success : AppTheme.surfaceBorder));
                                                            return Container(
                                                              width: 11,
                                                              height: 11,
                                                              decoration: BoxDecoration(
                                                                color: isOcc || isNotice || isHold ? dotCol : Colors.transparent,
                                                                shape: BoxShape.circle,
                                                                border: Border.all(
                                                                  color: isOcc || isNotice || isHold ? dotCol : AppTheme.textMuted,
                                                                  width: 1.5,
                                                                ),
                                                              ),
                                                            );
                                                          }).toList(),
                                                        ),
                                                        Text(
                                                          '${inrFormat.format(r.defaultRent)} · ${r.lastMeterReading.toStringAsFixed(0)}u',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(
                                                            fontSize: 10.5,
                                                            color: AppTheme.textSecondary,
                                                            fontFeatures: [FontFeature.tabularFigures()],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                            )
                                          else
                                            ...secRooms.map((r) {
                                              final rBeds = c.beds.where((b) => b.roomId == r.id).toList();
                                              final occCount = rBeds
                                                  .where((b) => c.activeTenancyForBed(b.id) != null || b.status == 'occupied')
                                                  .length;
                                              return Padding(
                                                padding: const EdgeInsets.only(bottom: 10),
                                                child: Card(
                                                  child: Padding(
                                                    padding: const EdgeInsets.all(14),
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Row(
                                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                          children: [
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                                              decoration: BoxDecoration(
                                                                color: primary.withValues(alpha: 0.12),
                                                                borderRadius: BorderRadius.circular(8),
                                                              ),
                                                              child: Text(
                                                                'Rm ${r.roomNo}',
                                                                style: TextStyle(
                                                                  color: primary,
                                                                  fontWeight: FontWeight.w700,
                                                                  fontSize: 12,
                                                                ),
                                                              ),
                                                            ),
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                              decoration: BoxDecoration(
                                                                color: AppTheme.daylightCanvas,
                                                                borderRadius: BorderRadius.circular(8),
                                                                border: Border.all(color: AppTheme.surfaceBorder),
                                                              ),
                                                              child: Text(
                                                                '${r.lastMeterReading.toStringAsFixed(0)} kWh · $occCount/${rBeds.length}',
                                                                style: const TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight: FontWeight.w600,
                                                                  color: AppTheme.textPrimary,
                                                                  fontFeatures: [FontFeature.tabularFigures()],
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(height: 10),
                                                        LayoutBuilder(
                                                          builder: (ctx, constraints) {
                                                            final cardW = rBeds.length == 1
                                                                ? constraints.maxWidth
                                                                : (constraints.maxWidth - 8) / 2;
                                                            return Wrap(
                                                              spacing: 8,
                                                              runSpacing: 8,
                                                              children: rBeds
                                                                  .map((b) => _buildBedCard(r, b, cardW, heldBedIds, primary))
                                                                  .toList(),
                                                            );
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),

                // TAB 2: RESIDENTS DIRECTORY (Scoped to this PG)
                ResidentsListBody(
                  ctrl: c,
                  scopedPropertyId: activeProp?.id,
                ),

                // TAB 3: LEADS & BED HOLDS (Scoped to this PG)
                propLeads.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.person_search_rounded, size: 36, color: AppTheme.textMuted),
                              SizedBox(height: 10),
                              Text(
                                'No active enquiries or bed holds yet.',
                                style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Walk-in enquiries & bed holds logged in Operations -> Enquiries appear here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: propLeads.length,
                        itemBuilder: (_, i) {
                          final l = propLeads[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: ListTile(
                                title: Text('${l.name} · ${l.phone}',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                subtitle: Text(
                                  '${c.propertyName(l.propertyId)} · ${l.stage.toUpperCase()}${l.tokenAmount > 0 ? ' · Token ${inrFormat.format(l.tokenAmount)}' : ''}${l.heldBedId != null ? ' · Held ${c.bedLabelById(l.heldBedId)}' : ''}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (l.phone.isNotEmpty)
                                      IconButton(
                                        tooltip: 'WhatsApp Enquiry',
                                        icon: const WhatsAppIcon(size: 18, color: AppTheme.success),
                                        onPressed: () => c.shareOnWhatsApp(
                                          phone: l.phone,
                                          message: 'Hi ${l.name}, following up on your PG visit at ${c.propertyName(l.propertyId)} (${c.brand.appName}).',
                                        ),
                                      ),
                                    PopupMenuButton<String>(
                                      onSelected: (st) async {
                                        try {
                                          await c.updateLeadStage(l.id, st);
                                        } catch (e) {
                                          if (context.mounted) {
                                            showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                                          }
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(value: 'visit_scheduled', child: Text('Mark Visit Scheduled')),
                                        PopupMenuItem(value: 'token_hold', child: Text('Mark Token Hold')),
                                        PopupMenuItem(value: 'converted', child: Text('Mark Converted ✓')),
                                        PopupMenuItem(value: 'lost', child: Text('Mark Lost')),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
