import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/l10n.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerPropertiesScreen extends StatefulWidget {
  final AppController ctrl;
  const OwnerPropertiesScreen({super.key, required this.ctrl});

  @override
  State<OwnerPropertiesScreen> createState() => _OwnerPropertiesScreenState();
}

class _OwnerPropertiesScreenState extends State<OwnerPropertiesScreen> {
  String? _selectedPropertyId;
  int? _selectedFloor;
  String _bedFilter = 'all';

  void _openAddPropertySheet() {
    final nameCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Gurugram');
    final addrCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '10');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.ctrl.t('add_property'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Property Name')),
            const SizedBox(height: 10),
            TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City')),
            const SizedBox(height: 10),
            TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Address')),
            const SizedBox(height: 10),
            TextField(
              controller: rateCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Electricity ₹ / Unit'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                try {
                  await widget.ctrl.addProperty(
                    name: nameCtrl.text,
                    city: cityCtrl.text,
                    address: addrCtrl.text,
                    electricityRate: double.tryParse(rateCtrl.text) ?? 10,
                  );
                } catch (e) {
                  if (mounted) showSnack(context, e.toString(), isError: true);
                }
              },
              child: Text(widget.ctrl.t('save_changes')),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddRoomSheet() {
    if (widget.ctrl.properties.isEmpty) return;
    String propId = _selectedPropertyId ?? widget.ctrl.properties.first.id;
    final floorCtrl = TextEditingController(text: '1');
    final roomCtrl = TextEditingController();
    final rentCtrl = TextEditingController(text: '8500');
    final meterCtrl = TextEditingController(text: '0');
    int sharing = 2;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.ctrl.t('add_room'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: propId,
                  items: widget.ctrl.properties
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) => setS(() => propId = v!),
                  decoration: const InputDecoration(labelText: 'Property'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: floorCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Floor No'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: roomCtrl,
                        decoration: const InputDecoration(labelText: 'Room No (204)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: sharing,
                  items: [1, 2, 3, 4]
                      .map((s) => DropdownMenuItem(value: s, child: Text('$s-Sharing')))
                      .toList(),
                  onChanged: (v) => setS(() => sharing = v!),
                  decoration: const InputDecoration(labelText: 'Beds / Sharing'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rentCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: widget.ctrl.t('monthly_rent')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: meterCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Initial Sub-Meter Reading (kWh)'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (roomCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    try {
                      await widget.ctrl.addRoomWithBeds(
                        propertyId: propId,
                        floorNo: int.tryParse(floorCtrl.text) ?? 1,
                        roomNo: roomCtrl.text,
                        sharingType: sharing,
                        defaultRent: double.tryParse(rentCtrl.text) ?? 8500,
                        initialMeterReading: double.tryParse(meterCtrl.text) ?? 0,
                      );
                    } catch (e) {
                      if (mounted) showSnack(context, e.toString(), isError: true);
                    }
                  },
                  child: Text(widget.ctrl.t('save_changes')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCheckInSheet(PgRoom room, PgBed bed) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final rentCtrl = TextEditingController(text: room.defaultRent.toStringAsFixed(0));
    final depCtrl = TextEditingController(text: room.defaultRent.toStringAsFixed(0));
    final graceCtrl = TextEditingController(text: '7');
    String cycle = 'first_to_first';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${widget.ctrl.t('checkin_tenant')} · RM ${room.roomNo}-${bed.bedLabel}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: widget.ctrl.t('full_name'))),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: widget.ctrl.t('phone_10')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tenant Login PIN/Password (Optional, min 6)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(labelText: widget.ctrl.t('email_optional')),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: rentCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: widget.ctrl.t('monthly_rent')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: depCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: widget.ctrl.t('security_deposit')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: cycle,
                  items: [
                    DropdownMenuItem(value: 'first_to_first', child: Text(widget.ctrl.t('cycle_first'))),
                    DropdownMenuItem(value: 'join_date', child: Text(widget.ctrl.t('cycle_join'))),
                  ],
                  onChanged: (v) => setS(() => cycle = v!),
                  decoration: InputDecoration(labelText: widget.ctrl.t('billing_cycle')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: graceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Grace Buffer Days (e.g. 7)'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    try {
                      await widget.ctrl.checkInTenant(
                        bed: bed,
                        tenantName: nameCtrl.text,
                        tenantPhone: phoneCtrl.text,
                        monthlyRent: double.tryParse(rentCtrl.text) ?? room.defaultRent,
                        securityDeposit: double.tryParse(depCtrl.text) ?? room.defaultRent,
                        billingCycle: cycle,
                        graceDays: int.tryParse(graceCtrl.text) ?? 7,
                        initialPassword: passCtrl.text,
                        tenantEmail: emailCtrl.text,
                      );
                      if (mounted) showSnack(context, 'Tenant checked in!');
                    } catch (e) {
                      if (mounted) showSnack(context, e.toString(), isError: true);
                    }
                  },
                  child: Text('${widget.ctrl.t('checkin_tenant')} →'),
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
    final graceCtrl = TextEditingController(text: ten.graceDays.toString());
    String cycle = ten.billingCycle;
    final vacantBeds = c.beds.where((b) => b.status == 'vacant').toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(ten.tenantName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    StatusPill(text: 'Deposit ${inrFormat.format(ten.securityDeposit)}', color: AppTheme.success),
                  ],
                ),
                Text('Phone: ${ten.tenantPhone} · ${c.bedLabelById(ten.bedId)}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                const SizedBox(height: 14),
                TextField(
                  controller: rentCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: c.t('monthly_rent')),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: cycle,
                  items: [
                    DropdownMenuItem(value: 'first_to_first', child: Text(c.t('cycle_first'))),
                    DropdownMenuItem(value: 'join_date', child: Text(c.t('cycle_join'))),
                  ],
                  onChanged: (v) => setS(() => cycle = v!),
                  decoration: InputDecoration(labelText: c.t('billing_cycle')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: graceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Grace Buffer Days'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        c.shareOnWhatsApp(
                          phone: ten.tenantPhone,
                          message:
                              'Namaste ${ten.tenantName}, your monthly PG dues at ${c.brand.appName} (${c.bedLabelById(ten.bedId)}) are ready in the app. Please pay via Owner UPI ${c.org?.ownerUpiId ?? ''} and submit your 12-digit UTR.',
                        );
                      },
                      icon: const Icon(Icons.chat_rounded, size: 16, color: AppTheme.success),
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
                      graceDays: int.tryParse(graceCtrl.text) ?? ten.graceDays,
                    );
                  },
                  child: Text(c.t('save_changes')),
                ),
              ],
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
              DropdownButtonFormField<PgBed>(
                initialValue: targetBed,
                items: vacantBeds
                    .map((b) => DropdownMenuItem(value: b, child: Text(c.bedLabelById(b.id))))
                    .toList(),
                onChanged: (v) => setS(() => targetBed = v!),
                decoration: const InputDecoration(labelText: 'New Vacant Bed'),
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

  void _openAddLeadSheet() {
    final c = widget.ctrl;
    if (c.properties.isEmpty) return;
    String propId = _selectedPropertyId ?? c.properties.first.id;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final tokenCtrl = TextEditingController(text: '0');
    final notesCtrl = TextEditingController();
    String stage = 'visit_scheduled';
    String? heldBedId;
    final vacantBeds = c.beds.where((b) => b.status == 'vacant').toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(c.t('add_lead'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t('full_name'))),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: c.t('phone_10')),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: stage,
                  items: const [
                    DropdownMenuItem(value: 'enquiry', child: Text('New Enquiry')),
                    DropdownMenuItem(value: 'visit_scheduled', child: Text('Visit Scheduled')),
                    DropdownMenuItem(value: 'token_hold', child: Text('Token Paid · Hold Bed')),
                  ],
                  onChanged: (v) => setS(() => stage = v!),
                  decoration: const InputDecoration(labelText: 'Lead Stage'),
                ),
                const SizedBox(height: 8),
                if (vacantBeds.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: heldBedId,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('No Bed Held Yet')),
                      ...vacantBeds.map((b) => DropdownMenuItem(value: b.id, child: Text(c.bedLabelById(b.id)))),
                    ],
                    onChanged: (v) => setS(() => heldBedId = v),
                    decoration: const InputDecoration(labelText: 'Hold Vacant Bed (Optional)'),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: tokenCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Token Received (₹)'),
                ),
                const SizedBox(height: 8),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Visit Date / Preferences')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    await c.addLead(
                      propertyId: propId,
                      name: nameCtrl.text,
                      phone: phoneCtrl.text,
                      source: 'Direct / WhatsApp',
                      stage: stage,
                      heldBedId: heldBedId,
                      tokenAmount: double.tryParse(tokenCtrl.text) ?? 0,
                      notes: notesCtrl.text,
                    );
                  },
                  child: Text('${c.t('add_lead')} →'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final floors = c.rooms.map((r) => r.floorNo).toSet().toList()..sort();

    final filteredRooms = c.rooms.where((r) {
      if (_selectedPropertyId != null && r.propertyId != _selectedPropertyId) return false;
      if (_selectedFloor != null && r.floorNo != _selectedFloor) return false;
      final rBeds = c.beds.where((b) => b.roomId == r.id);
      if (_bedFilter == 'vacant') return rBeds.any((b) => b.status == 'vacant');
      if (_bedFilter == 'occupied') return rBeds.any((b) => b.status == 'occupied');
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            tabs: [
              Tab(text: 'Spatial Floor Matrix (${c.beds.length})'),
              Tab(text: '${c.t('leads_crm')} (${c.leads.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // TAB 1: SPATIAL FLOOR MATRIX
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: _selectedPropertyId,
                              items: [
                                DropdownMenuItem(value: null, child: Text(c.t('all_properties'))),
                                ...c.properties.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))),
                              ],
                              onChanged: (v) => setState(() => _selectedPropertyId = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: c.t('add_property'),
                            onPressed: _openAddPropertySheet,
                            icon: const Icon(Icons.add_business_rounded),
                          ),
                          IconButton.filled(
                            tooltip: c.t('add_room'),
                            onPressed: _openAddRoomSheet,
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                    ),
                    // Floor Blueprint Pills + Status Filter
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('ALL FL'),
                            selected: _selectedFloor == null,
                            onSelected: (_) => setState(() => _selectedFloor = null),
                          ),
                          const SizedBox(width: 6),
                          ...floors.map((fl) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text('FL 0$fl'),
                                  selected: _selectedFloor == fl,
                                  onSelected: (_) => setState(() => _selectedFloor = fl),
                                ),
                              )),
                          const SizedBox(width: 10),
                          for (final f in ['all', 'vacant', 'occupied'])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: Text(f == 'all' ? 'All Beds' : c.t(f)),
                                selected: _bedFilter == f,
                                onSelected: (_) => setState(() => _bedFilter = f),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // 2-Column Spatial Room Pods
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredRooms.length,
                        itemBuilder: (_, i) {
                          final r = filteredRooms[i];
                          final rBeds = c.beds.where((b) => b.roomId == r.id).toList();
                          final occCount = rBeds.where((b) => b.status == 'occupied').length;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppTheme.obsidian,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'RM ${r.roomNo}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              c.propertyName(r.propertyId),
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppTheme.muted),
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppTheme.stoneCanvas,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '⚡ ${r.lastMeterReading.toStringAsFixed(0)} kWh · $occCount/${r.sharingType}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.ink,
                                              fontFeatures: [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: rBeds.map((b) {
                                        final ten = c.activeTenancyForBed(b.id);
                                        final isOcc = ten != null;
                                        return InkWell(
                                          onTap: () => isOcc ? _openTenantInspectorSheet(ten) : _openCheckInSheet(r, b),
                                          borderRadius: BorderRadius.circular(14),
                                          child: Container(
                                            width: 155,
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: isOcc ? AppTheme.successBg : AppTheme.warningBg,
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(
                                                color: isOcc ? AppTheme.successBorder : AppTheme.warningBorder,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Text('Bed ${b.bedLabel}',
                                                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                                                    StatusPill(
                                                      text: isOcc ? c.t('occupied') : c.t('vacant'),
                                                      color: isOcc ? AppTheme.success : AppTheme.warning,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  isOcc ? ten.tenantName : (c.lang == AppLang.hi ? '+ चेक-इन करें' : '+ Tap to Check-in'),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: isOcc ? AppTheme.ink : AppTheme.warning,
                                                  ),
                                                ),
                                                Text(
                                                  isOcc
                                                      ? '${inrFormat.format(ten.monthlyRent)} · ${ten.billingCycle == 'first_to_first' ? '1st-1st' : 'Join'}'
                                                      : '${inrFormat.format(r.defaultRent)}/mo',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppTheme.muted,
                                                    fontFeatures: [FontFeature.tabularFigures()],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // TAB 2: LEADS CRM, VISITS & TOKEN HOLDS
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: ElevatedButton.icon(
                        onPressed: _openAddLeadSheet,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: Text(c.t('add_lead')),
                      ),
                    ),
                    Expanded(
                      child: c.leads.isEmpty
                          ? const Center(child: Text('No active enquiries or bed holds yet.'))
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: c.leads.length,
                              itemBuilder: (_, i) {
                                final l = c.leads[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Card(
                                    child: ListTile(
                                      title: Text('${l.name} · ${l.phone}',
                                          style: const TextStyle(fontWeight: FontWeight.w800)),
                                      subtitle: Text(
                                        '${c.propertyName(l.propertyId)} · ${l.stage.toUpperCase()}${l.tokenAmount > 0 ? ' · Token ${inrFormat.format(l.tokenAmount)}' : ''}${l.heldBedId != null ? ' · Held ${c.bedLabelById(l.heldBedId)}' : ''}',
                                      ),
                                      trailing: PopupMenuButton<String>(
                                        onSelected: (st) => c.updateLeadStage(l.id, st),
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'visit_scheduled', child: Text('Mark Visit Scheduled')),
                                          PopupMenuItem(value: 'token_hold', child: Text('Mark Token Hold')),
                                          PopupMenuItem(value: 'converted', child: Text('Mark Converted ✓')),
                                          PopupMenuItem(value: 'lost', child: Text('Mark Lost')),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
