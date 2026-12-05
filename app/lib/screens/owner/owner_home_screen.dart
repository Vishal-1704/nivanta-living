import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';
import 'residents_directory_screen.dart';
import 'tenant_profile_screen.dart';

class OwnerHomeScreen extends StatefulWidget {
  final AppController ctrl;
  final ValueChanged<int> onJumpToTab;

  const OwnerHomeScreen({
    super.key,
    required this.ctrl,
    required this.onJumpToTab,
  });

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  String _scope = 'this_month'; // 'this_month' | 'last_month' | 'yearly'
  String? _selectedPropertyId;

  Future<void> _callNumber(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    await launchUrl(Uri.parse('tel:+91$clean'), mode: LaunchMode.externalApplication);
  }

  void _openReminderQueueSheet(BuildContext context, List<PgInvoice> pending) {
    final ctrl = widget.ctrl;
    final sentIds = <String>{};
    bool isSendingBulk = false;
    String? bulkStatus;
    bool bulkIsError = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.78),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Remind Pending Residents',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text(
                    'Send automated rent reminders via WhatsApp Cloud API, or tap Send beside any resident to open WhatsApp directly.',
                    style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ctrl.brand.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: isSendingBulk
                        ? null
                        : () async {
                            setS(() {
                              isSendingBulk = true;
                              bulkStatus = null;
                              bulkIsError = false;
                            });
                            try {
                              final res = await ctrl.sendBulkRentRemindersViaCloudApi(pending);
                              final sent = res['sent'] ?? 0;
                              final skipped = res['skipped'] ?? 0;
                              final failed = res['failed'] ?? 0;
                              if (ctx.mounted) {
                                setS(() {
                                  isSendingBulk = false;
                                  bulkIsError = (sent == 0 && (failed is int ? failed > 0 : false));
                                  bulkStatus = 'WhatsApp API: Sent $sent · Skipped $skipped · Failed $failed';
                                });
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                setS(() {
                                  isSendingBulk = false;
                                  bulkIsError = true;
                                  bulkStatus = e.toString().replaceFirst('Exception: ', '');
                                });
                              }
                            }
                          },
                    icon: isSendingBulk
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.campaign_rounded, size: 18),
                    label: Text(isSendingBulk ? 'Sending Reminders...' : 'Remind All to Pay Rent (${pending.length})'),
                  ),
                  if (bulkStatus != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: bulkIsError ? AppTheme.dangerBg : AppTheme.successBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: bulkIsError ? AppTheme.dangerBorder : AppTheme.successBorder),
                      ),
                      child: Text(
                        bulkStatus!,
                        style: TextStyle(
                          fontSize: 12,
                          color: bulkIsError ? AppTheme.danger : AppTheme.success,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: pending.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, color: AppTheme.surfaceBorder),
                      itemBuilder: (_, i) {
                        final inv = pending[i];
                        final ten = ctrl.tenancyById(inv.tenancyId);
                        final roomTxt = ten != null ? ctrl.roomLabel(ten.roomId) : '-';
                        final isSent = sentIds.contains(inv.id);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${ten?.tenantName ?? 'Tenant'} · $roomTxt',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Due ${inrFormat.format(inv.balanceDue)} (${inv.billingMonth})${(ten?.tenantPhone ?? '').isEmpty ? ' · No phone saved' : ''}',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                          trailing: isSent
                              ? OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: AppTheme.successBg,
                                    foregroundColor: AppTheme.success,
                                    side: const BorderSide(color: AppTheme.successBorder),
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  ),
                                  onPressed: (ten?.tenantPhone ?? '').isEmpty
                                      ? null
                                      : () {
                                          ctrl.shareOnWhatsApp(
                                            phone: ten!.tenantPhone,
                                            message:
                                                'Hi ${ten.tenantName}, gentle reminder for ${inv.billingMonth} PG rent of ${inrFormat.format(inv.balanceDue)} at ${ctrl.brand.appName} ($roomTxt). Pay via UPI: ${ctrl.org?.ownerUpiId ?? ''}',
                                          );
                                        },
                                  icon: const Icon(Icons.check_rounded, size: 15),
                                  label: const Text('Resend', style: TextStyle(fontSize: 12)),
                                )
                              : FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.success,
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  ),
                                  onPressed: (ten?.tenantPhone ?? '').isEmpty
                                      ? null
                                      : () {
                                          setS(() => sentIds.add(inv.id));
                                          ctrl.shareOnWhatsApp(
                                            phone: ten!.tenantPhone,
                                            message:
                                                'Hi ${ten.tenantName}, gentle reminder for ${inv.billingMonth} PG rent of ${inrFormat.format(inv.balanceDue)} at ${ctrl.brand.appName} ($roomTxt). Pay via UPI: ${ctrl.org?.ownerUpiId ?? ''}',
                                          );
                                        },
                                  icon: const WhatsAppIcon(size: 15, color: Colors.white),
                                  label: const Text('Send', style: TextStyle(fontSize: 12)),
                                ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final primary = ctrl.brand.primaryColor;
    final scopeProp = (_selectedPropertyId != null && ctrl.properties.any((p) => p.id == _selectedPropertyId))
        ? _selectedPropertyId
        : null;

    final scopedBeds = scopeProp == null
        ? ctrl.beds
        : ctrl.beds.where((b) => b.propertyId == scopeProp).toList();
    final totalBeds = scopedBeds.length;
    final occBeds = scopedBeds.where((b) => b.status == 'occupied').length;
    final vacantBeds = scopedBeds.where((b) => b.status == 'vacant').length;
    final cashInHand = ctrl.cashInHandForProperty(scopeProp);

    final stats = ctrl.computeOverviewAnalytics(scope: _scope, propertyId: scopeProp);
    final collectionPct = stats.expected > 0
        ? ((stats.collected / stats.expected) * 100).clamp(0, 100).round()
        : (stats.collected > 0 ? 100 : 0);

    final pendingPays = ctrl.payments
        .where((p) => p.status == 'pending_verification' && (scopeProp == null || p.propertyId == scopeProp))
        .toList();
    final pendingMeters = ctrl.meterReadings
        .where((m) => m.status == 'pending_owner' && (scopeProp == null || m.propertyId == scopeProp))
        .toList();
    final pendingSettlements = ctrl.settlements
        .where((s) => s.status == 'pending_owner' && (scopeProp == null || s.propertyId == scopeProp))
        .toList();
    final pendingTransfers = ctrl.roomTransfers
        .where((t) => t.status == 'pending' && (scopeProp == null || t.propertyId == scopeProp))
        .toList();
    final openComplaints = ctrl.complaints
        .where((k) => k.status != 'resolved' && (scopeProp == null || k.propertyId == scopeProp))
        .toList();
    final pendingInvoices = ctrl.invoices
        .where((inv) => inv.balanceDue > 0 && (scopeProp == null || inv.propertyId == scopeProp))
        .toList();

    final actionParts = <String>[
      if (pendingPays.isNotEmpty) '${pendingPays.length} UPI Proof${pendingPays.length == 1 ? '' : 's'}',
      if (pendingMeters.isNotEmpty) '${pendingMeters.length} Meter${pendingMeters.length == 1 ? '' : 's'}',
      if (pendingSettlements.isNotEmpty)
        '${pendingSettlements.length} Settlement${pendingSettlements.length == 1 ? '' : 's'}',
      if (pendingTransfers.isNotEmpty) '${pendingTransfers.length} Transfer${pendingTransfers.length == 1 ? '' : 's'}',
      if (openComplaints.isNotEmpty) '${openComplaints.length} Issue${openComplaints.length == 1 ? '' : 's'}',
    ];

    double maxBar = 1;
    for (final b in stats.bars) {
      final top = b.expected > b.collected ? b.expected : b.collected;
      if (top > maxBar) maxBar = top;
    }

    return RefreshIndicator(
      onRefresh: () => ctrl.loadWorkspace(quiet: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // LAYER 1: RENT & COLLECTION CARD (Time-scoped BI + 6-month trend + single primary CTA)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.obsidianMetalCard(primary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Rent & Collection',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (ctrl.properties.length > 1)
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => showInSheetOptionPicker<String?>(
                          context,
                          title: 'Filter Overview by PG',
                          selectedValue: scopeProp,
                          options: [
                            const PickerOption<String?>(value: null, label: 'All PGs'),
                            ...ctrl.properties.map((p) => PickerOption<String?>(
                                  value: p.id,
                                  label: p.name,
                                  subtitle: p.city,
                                )),
                          ],
                          onSelected: (v) => setState(() => _selectedPropertyId = v),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 140),
                                child: Text(
                                  scopeProp != null ? ctrl.propertyName(scopeProp) : 'All PGs',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: primary),
                                ),
                              ),
                              Icon(Icons.arrow_drop_down_rounded, size: 16, color: primary),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                // Full-width 3-Segment Period Switcher
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppTheme.daylightCanvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: Row(
                    children: [
                      for (final p in const [
                        ('this_month', 'This Month'),
                        ('last_month', 'Last Month'),
                        ('yearly', 'This Year'),
                      ])
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => setState(() => _scope = p.$1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _scope == p.$1 ? primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                p.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _scope == p.$1 ? Colors.white : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Collected (${stats.periodLabel})',
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            inrFormat.format(stats.collected),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (stats.deltaPct != null)
                          StatusPill(
                            text:
                                '${stats.deltaPct! >= 0 ? '↑ +' : '↓ '}${stats.deltaPct}% vs ${stats.compareLabel}',
                            color: stats.deltaPct! >= 0 ? AppTheme.success : AppTheme.danger,
                          ),
                        const SizedBox(height: 4),
                        Text(
                          'of ${inrFormat.format(stats.expected)} ($collectionPct%)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: collectionPct / 100.0,
                    minHeight: 7,
                    backgroundColor: AppTheme.surfaceBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(primary),
                  ),
                ),
                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pending: ${inrFormat.format(stats.pending)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: stats.pending > 0 ? AppTheme.danger : AppTheme.success,
                      ),
                    ),
                    Text(
                      'Expenses: ${inrFormat.format(stats.expenses)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Slim 6-Month Collection Bar Trend
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                  decoration: BoxDecoration(
                    color: AppTheme.daylightCanvas,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '6-Month Collection Trend',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 62,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: stats.bars.map((b) {
                            final hFrac = maxBar > 0 ? (b.collected / maxBar).clamp(0.08, 1.0) : 0.08;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Flexible(
                                      child: FractionallySizedBox(
                                        heightFactor: hFrac,
                                        alignment: Alignment.bottomCenter,
                                        child: Container(
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: b.isCurrent ? primary : primary.withValues(alpha: 0.28),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      b.label,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: b.isCurrent ? FontWeight.w700 : FontWeight.w500,
                                        color: b.isCurrent ? AppTheme.textPrimary : AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                if (pendingInvoices.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: ctrl.busy ? null : () => _openReminderQueueSheet(context, pendingInvoices),
                      icon: const WhatsAppIcon(size: 16, color: Colors.white),
                      label: Text(
                        'Remind Pending (${pendingInvoices.length})',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // LAYER 2: 3 TAPPABLE CAPACITY & CASH KPI PILLS
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  value: '$occBeds/$totalBeds',
                  label: 'Residents ›',
                  color: primary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ResidentsDirectoryScreen(ctrl: ctrl, initialPropertyId: scopeProp),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiTile(
                  value: '$vacantBeds',
                  label: 'Vacant ›',
                  color: vacantBeds > 0 ? AppTheme.info : AppTheme.success,
                  onTap: () => widget.onJumpToTab(1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiTile(
                  value: cashInHand == 0 ? '₹0' : inrFormat.format(cashInHand.abs()),
                  label: cashInHand > 0
                      ? 'Staff Cash ›'
                      : (cashInHand < 0 ? 'Staff Owed ›' : 'Settled ›'),
                  color: cashInHand > 0
                      ? AppTheme.warning
                      : (cashInHand < 0 ? AppTheme.danger : AppTheme.success),
                  onTap: () => widget.onJumpToTab(2),
                ),
              ),
            ],
          ),

          if (actionParts.isNotEmpty) ...[
            const SizedBox(height: 12),
            // LAYER 2B: DYNAMIC NEEDS YOUR ACTION STRIP
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => widget.onJumpToTab(2),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.warningBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.warningBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      size: 19,
                      color: AppTheme.warning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Needs action: ${actionParts.join(' · ')}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),

          // LAYER 3: RENT FOLLOW-UP (Visible cleanly above/near the fold)
          if (pendingInvoices.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Rent Follow-Up',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                ),
                TextButton(
                  onPressed: () => widget.onJumpToTab(3),
                  child: const Text('View All →', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            ...pendingInvoices.take(4).map((inv) {
              final ten = ctrl.tenancyById(inv.tenancyId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: ten == null
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TenantProfileScreen(ctrl: ctrl, tenancy: ten)),
                            ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ten?.tenantName ?? 'Tenant',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${ten != null ? '${ctrl.propertyName(ten.propertyId)} · ${ctrl.roomLabel(ten.roomId)}' : '-'} · Balance ${inrFormat.format(inv.balanceDue)}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          if ((ten?.tenantPhone ?? '').isNotEmpty)
                            IconButton(
                              tooltip: 'Call Tenant',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.call_outlined, size: 19, color: AppTheme.textPrimary),
                              onPressed: () => _callNumber(ten!.tenantPhone),
                            ),
                          IconButton(
                            tooltip: 'Send WhatsApp Reminder',
                            visualDensity: VisualDensity.compact,
                            icon: const WhatsAppIcon(size: 19, color: AppTheme.success),
                            onPressed: () {
                              ctrl.shareOnWhatsApp(
                                phone: ten?.tenantPhone ?? '',
                                message:
                                    'Hi ${ten?.tenantName ?? ''}, gentle reminder for ${inv.billingMonth} rent of ${inrFormat.format(inv.balanceDue)} (${ctrl.brand.appName}). Pay via UPI: ${ctrl.org?.ownerUpiId ?? ''}',
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _KpiTile({
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.surfaceBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
