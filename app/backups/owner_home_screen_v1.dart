import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';
import 'residents_directory_screen.dart';
import 'tenant_profile_screen.dart';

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

  void _openReminderQueueSheet(BuildContext context, List<PgInvoice> pending) {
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
    final totalBeds = ctrl.beds.length;
    final occBeds = ctrl.beds.where((b) => b.status == 'occupied').length;
    final vacantBeds = ctrl.beds.where((b) => b.status == 'vacant').length;
    final occPct = totalBeds > 0 ? ((occBeds / totalBeds) * 100).round() : 0;

    final pendingPays = ctrl.payments.where((p) => p.status == 'pending_verification').toList();
    final pendingMeters = ctrl.meterReadings.where((m) => m.status == 'pending_owner').toList();
    final pendingSettlements = ctrl.settlements.where((s) => s.status == 'pending_owner').toList();
    final pendingTransfers = ctrl.roomTransfers.where((t) => t.status == 'pending').toList();
    final pendingInvoices = ctrl.invoices.where((inv) => inv.balanceDue > 0).toList();
    final cashInHand = ctrl.cashInHandForProperty(null);

    final expectedTotal = ctrl.totalCollectedThisMonth + ctrl.totalPendingRent;
    final collectionPct = expectedTotal > 0
        ? ((ctrl.totalCollectedThisMonth / expectedTotal) * 100).clamp(0, 100).round()
        : 100;

    final primary = ctrl.brand.primaryColor;
    final approvalCount = pendingPays.length + pendingMeters.length + pendingSettlements.length + pendingTransfers.length;

    return RefreshIndicator(
      onRefresh: () => ctrl.loadWorkspace(quiet: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // 1. Calm Operational Pulse Card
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
                      'PG PULSE · ${ctrl.properties.length} ${ctrl.properties.length == 1 ? 'PG' : 'PGs'}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    StatusPill(text: '$occPct% Occupied', color: AppTheme.success),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ResidentsDirectoryScreen(ctrl: ctrl)),
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Active Residents',
                                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                ),
                                SizedBox(width: 2),
                                Icon(Icons.chevron_right_rounded, size: 15, color: AppTheme.textSecondary),
                              ],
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

                // Collection Progress Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Monthly Collection',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    Text(
                      '${inrFormat.format(ctrl.totalCollectedThisMonth)} ($collectionPct%)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.success,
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
                      'Remaining cycle: ${inrFormat.format(ctrl.totalPendingRent)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
                    ),
                    Text(
                      'Cash with Staff: ${inrFormat.format(cashInHand)}',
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
                                  _openReminderQueueSheet(context, pendingInvoices);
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
                        icon: pendingInvoices.isNotEmpty
                            ? const WhatsAppIcon(size: 16, color: Colors.white)
                            : const Icon(Icons.bolt_rounded, size: 16),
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

          const SizedBox(height: 14),

          // 2. Crisp 2x2 Quick Shortcuts (Positive Action Hub)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.50,
            children: [
              _QuickActionCard(
                icon: Icons.verified_rounded,
                iconBg: approvalCount > 0 ? AppTheme.dangerBg : AppTheme.successBg,
                iconColor: approvalCount > 0 ? AppTheme.danger : AppTheme.success,
                title: 'Approvals',
                subtitle: approvalCount > 0 ? '$approvalCount awaiting review' : 'All caught up ✓',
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
                icon: Icons.apartment_rounded,
                iconBg: AppTheme.infoBg,
                iconColor: AppTheme.info,
                title: 'PGs & Rooms',
                subtitle: '${ctrl.properties.length} PGs · $vacantBeds Vacant',
                onTap: () => onJumpToTab(1),
              ),
              _QuickActionCard(
                icon: Icons.people_alt_rounded,
                iconBg: primary.withValues(alpha: 0.1),
                iconColor: primary,
                title: 'Residents & KYC',
                subtitle: '${ctrl.tenancies.where((t) => t.status != 'checked_out').length} Active · KYC',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ResidentsDirectoryScreen(ctrl: ctrl)),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 3. Upcoming / Pending Rent Follow-Up
          if (pendingInvoices.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Rent Follow-Up',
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
                    onTap: ten == null
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TenantProfileScreen(ctrl: ctrl, tenancy: ten)),
                            ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    title: Text(
                      ten?.tenantName ?? 'Tenant',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${ten != null ? ctrl.roomLabel(ten.roomId) : '-'} · Balance ${inrFormat.format(inv.balanceDue)}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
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
              );
            }),
            const SizedBox(height: 10),
          ],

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
                    maxLines: 2,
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
