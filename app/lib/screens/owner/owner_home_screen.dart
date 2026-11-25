import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerHomeScreen extends StatelessWidget {
  final AppController ctrl;
  final ValueChanged<int> onJumpToTab;

  const OwnerHomeScreen({
    super.key,
    required this.ctrl,
    required this.onJumpToTab,
  });

  void _openAuditLogSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Activity History',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ctrl.auditLogs.isEmpty
                  ? const Center(child: Text('No activity recorded yet.'))
                  : ListView.separated(
                      itemCount: ctrl.auditLogs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, color: AppTheme.surfaceBorder),
                      itemBuilder: (_, i) {
                        final log = ctrl.auditLogs[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.verified_user_outlined, size: 18, color: AppTheme.success),
                          title: Text(
                            '${log.action.toUpperCase()} · ${log.entityType}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            DateFormat('dd MMM, hh:mm a').format(log.createdAt),
                            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _callNumber(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    await launchUrl(Uri.parse('tel:+91$clean'), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final totalBeds = ctrl.beds.length;
    final occBeds = ctrl.beds.where((b) => b.status == 'occupied').length;
    final vacantBeds = ctrl.beds.where((b) => b.status == 'vacant').length;
    final occPct = totalBeds > 0 ? ((occBeds / totalBeds) * 100).round() : 0;

    final pendingPays = ctrl.payments.where((p) => p.status == 'pending_verification').toList();
    final pendingMeters = ctrl.meterReadings.where((m) => m.status == 'pending_owner').toList();
    final openComplaints = ctrl.complaints.where((k) => k.status != 'resolved').toList();
    final pendingSettlements = ctrl.settlements.where((s) => s.status == 'pending_owner').toList();
    final pendingInvoices = ctrl.invoices.where((inv) => inv.balanceDue > 0).toList();
    final cashInHand = ctrl.cashInHandForProperty(null);

    final expectedTotal = ctrl.totalCollectedThisMonth + ctrl.totalPendingRent;
    final collectionPct = expectedTotal > 0
        ? ((ctrl.totalCollectedThisMonth / expectedTotal) * 100).clamp(0, 100).round()
        : 100;

    final primary = ctrl.brand.primaryColor;
    final attentionCount = pendingPays.length + pendingMeters.length + pendingSettlements.length + openComplaints.length;

    return RefreshIndicator(
      onRefresh: ctrl.loadWorkspace,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // 1. 10-Second Health Pulse Card (Zero Technical Jargon)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppTheme.obsidianMetalCard(primary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TODAY\'S SUMMARY · ${ctrl.properties.length} PGs',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    StatusPill(text: '$occPct% Filled', color: AppTheme.success),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Occupied Beds',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$occBeds / $totalBeds Beds',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => onJumpToTab(1),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bed_rounded, size: 16, color: primary),
                            const SizedBox(width: 5),
                            Text(
                              '$vacantBeds Ready',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: primary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Rent Collection Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Rent Collected',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    Text(
                      '${inrFormat.format(ctrl.totalCollectedThisMonth)} ($collectionPct%)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: collectionPct / 100.0,
                    minHeight: 7,
                    backgroundColor: AppTheme.surfaceBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(primary),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pending: ${inrFormat.format(ctrl.totalPendingRent)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.warning),
                    ),
                    Text(
                      'With Caretaker: ${inrFormat.format(cashInHand)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Primary Owner Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: ctrl.busy
                            ? null
                            : () async {
                                if (pendingInvoices.isNotEmpty) {
                                  final msg = pendingInvoices.take(8).map((inv) {
                                    final ten = ctrl.tenancyById(inv.tenancyId);
                                    return '• ${ten?.tenantName ?? 'Tenant'} (${ten != null ? ctrl.roomLabel(ten.roomId) : '-'}): ${inrFormat.format(inv.balanceDue)}';
                                  }).join('\n');
                                  await ctrl.shareOnWhatsApp(
                                    phone: '',
                                    message:
                                        '${ctrl.brand.appName} Rent Reminder (${pendingInvoices.length} pending):\n$msg\nPlease pay directly via UPI to ${ctrl.org?.ownerUpiId.isNotEmpty == true ? ctrl.org!.ownerUpiId : 'Owner UPI'}.',
                                  );
                                  return;
                                }
                                final messenger = ScaffoldMessenger.of(context);
                                try {
                                  final n = await ctrl.runMonthlyRentBilling();
                                  messenger.showSnackBar(
                                    SnackBar(content: Text('Checked / generated $n rent bills for this month')),
                                  );
                                } catch (e) {
                                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              },
                        icon: Icon(
                          pendingInvoices.isNotEmpty ? Icons.chat_rounded : Icons.bolt_rounded,
                          size: 16,
                        ),
                        label: Text(
                          pendingInvoices.isNotEmpty ? 'Remind Pending (${pendingInvoices.length})' : 'Generate Monthly Bills',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimary,
                        side: const BorderSide(color: AppTheme.surfaceBorder),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      ),
                      onPressed: () => _openAuditLogSheet(context),
                      child: const Text('History', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2. "Needs Your Attention" — 1-Tap Owner Decisions (Zero Data Entry!)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Needs Your Attention',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              if (attentionCount > 0)
                StatusPill(text: '$attentionCount Pending', color: AppTheme.warning),
            ],
          ),
          const SizedBox(height: 8),

          if (attentionCount == 0 && cashInHand <= 0)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.successBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.successBorder),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'All clear. Your caretaker has zero pending approvals or open issues.',
                      style: TextStyle(fontSize: 13, color: AppTheme.textPrimary, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (pendingPays.isNotEmpty)
              ...pendingPays.take(2).map((p) {
                final ten = ctrl.tenancyById(p.tenancyId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'UPI Check · ${inrFormat.format(p.amount)}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${ten?.tenantName ?? 'Tenant'} · UTR ${p.utrNumber}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            onPressed: ctrl.busy ? null : () => ctrl.verifyPayment(p.id, true),
                            child: const Text('Confirm'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            if (pendingMeters.isNotEmpty)
              ...pendingMeters.take(2).map((m) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Meter Photo · ${ctrl.roomLabel(m.roomId)}',
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${m.units.toStringAsFixed(0)} kWh · ${inrFormat.format(m.perTenantShare)}/bed',
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            if (m.photoUrl.isNotEmpty)
                              IconButton(
                                tooltip: 'View Meter Photo',
                                onPressed: () => showImagePreviewDialog(context, m.photoUrl, 'Meter Photo'),
                                icon: const Icon(Icons.photo_outlined, size: 20),
                              ),
                            FilledButton(
                              onPressed: ctrl.busy ? null : () => ctrl.publishMeterReading(m.id),
                              child: const Text('Publish'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )),
            if (cashInHand > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      'Cash with Caretaker: ${inrFormat.format(cashInHand)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text('Tap to mark cash handed over to you', style: TextStyle(fontSize: 12)),
                    trailing: FilledButton(
                      onPressed: () => onJumpToTab(2),
                      child: const Text('Settle'),
                    ),
                  ),
                ),
              ),
            if (openComplaints.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppTheme.dangerBg,
                      child: Icon(Icons.build_rounded, size: 18, color: AppTheme.danger),
                    ),
                    title: Text(
                      '${openComplaints.length} Open Maintenance ${openComplaints.length == 1 ? 'Issue' : 'Issues'}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      openComplaints.first.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: TextButton(
                      onPressed: () => ctrl.setOwnerGroundOps(true),
                      child: const Text('Open Ops'),
                    ),
                  ),
                ),
              ),
          ],

          const SizedBox(height: 14),

          // 3. Pending Rent Tenants (Direct 1-Tap WhatsApp / Call without digging)
          if (pendingInvoices.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pending Rent',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                ),
                TextButton(
                  onPressed: () => onJumpToTab(3),
                  child: const Text('View All →', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            ...pendingInvoices.take(4).map((inv) {
              final ten = ctrl.tenancyById(inv.tenancyId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    title: Text(
                      ten?.tenantName ?? 'Tenant',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${ten != null ? ctrl.roomLabel(ten.roomId) : '-'} · Due ${inrFormat.format(inv.balanceDue)}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.warning, fontWeight: FontWeight.w500),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if ((ten?.tenantPhone ?? '').isNotEmpty)
                          IconButton(
                            tooltip: 'Call Tenant',
                            icon: const Icon(Icons.call_outlined, size: 19, color: AppTheme.textPrimary),
                            onPressed: () => _callNumber(ten!.tenantPhone),
                          ),
                        IconButton(
                          tooltip: 'Send WhatsApp Reminder',
                          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19, color: AppTheme.success),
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
              );
            }),
            const SizedBox(height: 10),
          ],

          // 4. Crisp 2x2 Quick Shortcuts (Zero Ellipsis!)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              _QuickActionCard(
                icon: Icons.verified_rounded,
                iconBg: AppTheme.warningBg,
                iconColor: AppTheme.warning,
                title: 'Approvals',
                subtitle: '${pendingPays.length} UPI · ${pendingMeters.length} Meters',
                onTap: () => onJumpToTab(2),
              ),
              _QuickActionCard(
                icon: Icons.account_balance_wallet_rounded,
                iconBg: AppTheme.successBg,
                iconColor: AppTheme.success,
                title: 'Rent & Expenses',
                subtitle: inrFormat.format(ctrl.totalCollectedThisMonth),
                onTap: () => onJumpToTab(3),
              ),
              _QuickActionCard(
                icon: Icons.hotel_rounded,
                iconBg: AppTheme.infoBg,
                iconColor: AppTheme.info,
                title: 'Rooms & Leads',
                subtitle: '$vacantBeds Vacant · ${ctrl.leads.length} Leads',
                onTap: () => onJumpToTab(1),
              ),
              _QuickActionCard(
                icon: Icons.engineering_rounded,
                iconBg: primary.withValues(alpha: 0.1),
                iconColor: primary,
                title: 'Caretaker Mode',
                subtitle: 'Add tenant / meter',
                onTap: () => ctrl.setOwnerGroundOps(true),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 5. Properties Overview
          const Text(
            'Your Properties',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          ...ctrl.properties.map((p) {
            final pBeds = ctrl.beds.where((b) => b.propertyId == p.id).toList();
            final pOcc = pBeds.where((b) => b.status == 'occupied').length;
            final pCash = ctrl.cashInHandForProperty(p.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.apartment_rounded, color: primary, size: 20),
                  ),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    '${p.city} · ₹${p.electricityRate.toStringAsFixed(0)}/unit · Cash: ${inrFormat.format(pCash)}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  trailing: StatusPill(
                    text: '$pOcc / ${pBeds.length}',
                    color: pOcc == pBeds.length ? AppTheme.success : AppTheme.warning,
                  ),
                  onTap: () => onJumpToTab(1),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                    child: Icon(icon, size: 15, color: iconColor),
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 14, color: AppTheme.textSecondary),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 1),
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
