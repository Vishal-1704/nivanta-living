import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/billing_math.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class CaretakerHomeScreen extends StatelessWidget {
  final AppController ctrl;
  final ValueChanged<int> onJumpTab;

  const CaretakerHomeScreen({super.key, required this.ctrl, required this.onJumpTab});

  void _openQuickCheckInSheet(BuildContext context) {
    final activePropId = ctrl.activeCarePropertyId;
    final vacantBeds = ctrl.beds
        .where((b) => b.status == 'vacant' && (activePropId == null || b.propertyId == activePropId))
        .toList();
    if (vacantBeds.isEmpty) {
      showSnack(context, 'No vacant beds available in this PG right now.');
      return;
    }
    PgBed selectedBed = vacantBeds.first;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final rentCtrl = TextEditingController();
    final depCtrl = TextEditingController();
    String cycle = 'first_to_first';
    DateTime joinDate = DateTime.now();

    void syncDefaults(PgBed b) {
      final room = ctrl.rooms.firstWhere((r) => r.id == b.roomId, orElse: () => ctrl.rooms.first);
      rentCtrl.text = room.defaultRent.toStringAsFixed(0);
      depCtrl.text = room.defaultRent.toStringAsFixed(0);
    }

    syncDefaults(selectedBed);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final pgGrace = ctrl.graceDaysForProperty(selectedBed.propertyId);
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Quick Tenant Check-In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    SheetPickerField(
                      label: 'Select Vacant Bed',
                      valueText: ctrl.bedLabelById(selectedBed.id),
                      onTap: () => showInSheetOptionPicker<PgBed>(
                        ctx,
                        title: 'Select Vacant Bed',
                        selectedValue: selectedBed,
                        options: vacantBeds
                            .map((b) => PickerOption<PgBed>(
                                  value: b,
                                  label: ctrl.bedLabelById(b.id),
                                  subtitle:
                                      'Rent ₹${ctrl.rooms.where((r) => r.id == b.roomId).firstOrNull?.defaultRent.toStringAsFixed(0) ?? "-"}/mo',
                                ))
                            .toList(),
                        onSelected: (v) {
                          setS(() {
                            selectedBed = v;
                            syncDefaults(v);
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Tenant Name')),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: '10-Digit Mobile Number'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: pinCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tenant App Login PIN (Optional, min 6)',
                        hintText: 'Leave blank or enter 6+ char PIN',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: rentCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Rent (₹/mo)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: depCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Deposit (₹)'),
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
                          labelText: 'Move-In / Joining Date (Editable if joined earlier)',
                          suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                        child: Text(DateFormat('dd MMM yyyy').format(joinDate), style: const TextStyle(fontSize: 14)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('1st – 1st', style: TextStyle(fontSize: 12)),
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
                    const SizedBox(height: 6),
                    Text(
                      BillingMath.cycleSummary(joinDate: joinDate, billingCycle: cycle, graceDays: pgGrace),
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () async {
                        if (nameCtrl.text.trim().isEmpty) return;
                        final pinText = pinCtrl.text.trim();
                        if (pinText.isNotEmpty && pinText.length < 6) {
                          showSnack(ctx, 'App Login PIN must be at least 6 characters.', isError: true);
                          return;
                        }
                        Navigator.pop(ctx);
                        try {
                          await ctrl.checkInTenant(
                            bed: selectedBed,
                            tenantName: nameCtrl.text,
                            tenantPhone: phoneCtrl.text,
                            monthlyRent: double.tryParse(rentCtrl.text) ?? 8500,
                            securityDeposit: double.tryParse(depCtrl.text) ?? 8500,
                            billingCycle: cycle,
                            graceDays: pgGrace,
                            joinDate: joinDate,
                            initialPassword: pinText.isNotEmpty ? pinText : null,
                          );
                          if (context.mounted) {
                            showSnack(
                              context,
                              pinText.isNotEmpty ? 'Tenant checked in & app login created!' : 'Tenant checked in!',
                            );
                          }
                        } catch (e) {
                          if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                        }
                      },
                      child: const Text('Check-In Tenant'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activePropId = ctrl.activeCarePropertyId;
    final scopedRooms = activePropId == null
        ? ctrl.rooms
        : ctrl.rooms.where((r) => r.propertyId == activePropId).toList();
    final scopedBeds = activePropId == null
        ? ctrl.beds
        : ctrl.beds.where((b) => b.propertyId == activePropId).toList();
    final scopedComplaints = activePropId == null
        ? ctrl.complaints
        : ctrl.complaints.where((k) => k.propertyId == activePropId).toList();
    final scopedVisitors = activePropId == null
        ? ctrl.visitors
        : ctrl.visitors.where((v) => v.propertyId == activePropId).toList();
    final scopedMeters = activePropId == null
        ? ctrl.meterReadings
        : ctrl.meterReadings.where((m) => m.propertyId == activePropId).toList();

    final openComp = scopedComplaints.where((k) => k.status != 'resolved').length;
    final breached = scopedComplaints.where((k) => k.isSlaBreached).length;
    final expectedVisitors = scopedVisitors.where((v) => v.status == 'expected').length;
    final cashInHand = ctrl.cashInHandForProperty(activePropId);
    final primary = ctrl.brand.primaryColor;

    return RefreshIndicator(
      onRefresh: () => ctrl.loadWorkspace(quiet: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // 1. Clean Daylight Cash Custody Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppTheme.obsidianMetalCard(primary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TODAY\'S WORK PAD',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    StatusPill(text: '${scopedRooms.length} Rooms', color: primary),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Cash Held with You',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  inrFormat.format(cashInHand),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () => onJumpTab(1),
                        icon: const Icon(Icons.camera_alt_outlined, size: 16),
                        label: const Text('Snap Meter', maxLines: 1, style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimary,
                          side: const BorderSide(color: AppTheme.surfaceBorder),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => onJumpTab(2),
                        icon: const Icon(Icons.currency_rupee_rounded, size: 16),
                        label: const Text('Record Cash', maxLines: 1, style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. 4 Big Thumb-Friendly Action Cards (Faster than Paper Register!)
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.65,
            children: [
              _WorkTile(
                icon: Icons.person_add_alt_1_rounded,
                color: primary,
                title: 'New Check-In',
                subtitle: '${scopedBeds.where((b) => b.status == 'vacant').length} vacant beds',
                onTap: () => _openQuickCheckInSheet(context),
              ),
              _WorkTile(
                icon: Icons.electric_meter_rounded,
                color: AppTheme.info,
                title: 'Meter Reading',
                subtitle: '${scopedRooms.length} rooms tracked',
                onTap: () => onJumpTab(1),
              ),
              _WorkTile(
                icon: Icons.payments_outlined,
                color: AppTheme.success,
                title: 'Cash & Expense',
                subtitle: 'Log rent or bill',
                onTap: () => onJumpTab(2),
              ),
              _WorkTile(
                icon: Icons.build_rounded,
                color: openComp > 0 ? AppTheme.danger : AppTheme.textSecondary,
                title: 'Issues & Visitors',
                subtitle: '$openComp open · $expectedVisitors guests',
                onTap: () => onJumpTab(3),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: KpiCard(
                  label: 'Open Issues',
                  value: '$openComp ($breached SLA)',
                  color: openComp > 0 ? AppTheme.danger : AppTheme.success,
                  icon: Icons.build_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KpiCard(
                  label: 'Expected Guests',
                  value: '$expectedVisitors Today',
                  color: AppTheme.info,
                  icon: Icons.badge_rounded,
                ),
              ),
            ],
          ),

          if (scopedMeters.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Recent Meter Submissions',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            ...scopedMeters.take(5).map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      title: Text(
                        '${ctrl.roomLabel(m.roomId)} · ${m.units.toStringAsFixed(0)} kWh',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${inrFormat.format(m.perTenantShare)}/bed (${m.occupiedCount} occupied)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: StatusPill(
                        text: m.status == 'published' ? 'Published ✓' : 'Pending Owner',
                        color: m.status == 'published' ? AppTheme.success : AppTheme.warning,
                      ),
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _WorkTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _WorkTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, size: 17, color: color),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: AppTheme.textPrimary),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
