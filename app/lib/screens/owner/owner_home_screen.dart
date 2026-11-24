import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
            Text(
              ctrl.t('audit_trail'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ctrl.auditLogs.isEmpty
                  ? const Center(child: Text('No audit events recorded yet.'))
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

  @override
  Widget build(BuildContext context) {
    final totalBeds = ctrl.beds.length;
    final occBeds = ctrl.beds.where((b) => b.status == 'occupied').length;
    final vacantBeds = totalBeds - occBeds;
    final occPct = totalBeds > 0 ? ((occBeds / totalBeds) * 100).round() : 0;

    final pendingUtrs = ctrl.payments.where((p) => p.status == 'pending_verification').length;
    final pendingMeters = ctrl.meterReadings.where((m) => m.status == 'pending_owner').length;
    final openComplaints = ctrl.complaints.where((k) => k.status != 'resolved').length;
    final breachedComplaints = ctrl.complaints.where((k) => k.isSlaBreached).length;
    final pendingTransfers = ctrl.roomTransfers.where((r) => r.status == 'pending').length;
    final cashInHand = ctrl.cashInHandForProperty(null);

    final expectedTotal = ctrl.totalCollectedThisMonth + ctrl.totalPendingRent;
    final collectionPct = expectedTotal > 0
        ? ((ctrl.totalCollectedThisMonth / expectedTotal) * 100).clamp(0, 100).round()
        : 100;

    final primary = ctrl.brand.primaryColor;

    return RefreshIndicator(
      onRefresh: ctrl.loadWorkspace,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // 1. Clean Daylight Overview Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.surfaceBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Tag + Occupancy Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${ctrl.brand.appName.toUpperCase()} · ${ctrl.properties.length} PROPERTIES',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.successBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.successBorder),
                      ),
                      child: Text(
                        '$occPct% OCCUPIED',
                        style: const TextStyle(
                          color: AppTheme.success,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Operational Inventory Capacity
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Active Inventory',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w400),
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.bed_rounded, size: 16, color: primary),
                          const SizedBox(width: 5),
                          Text(
                            '$vacantBeds Ready Beds',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Collections Progress
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ctrl.t('rent_collected'),
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w400),
                    ),
                    Text(
                      '${inrFormat.format(ctrl.totalCollectedThisMonth)} ($collectionPct%)',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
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
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppTheme.warning),
                    ),
                    Text(
                      'Cash: ${inrFormat.format(cashInHand)}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: ctrl.busy
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                try {
                                  final n = await ctrl.runMonthlyRentBilling();
                                  messenger.showSnackBar(
                                    SnackBar(content: Text('Generated / checked $n monthly rent invoices!')),
                                  );
                                } catch (e) {
                                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              },
                        icon: const Icon(Icons.bolt_rounded, size: 16),
                        label: Text(ctrl.t('run_monthly_rent'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimary,
                        side: const BorderSide(color: AppTheme.surfaceBorder),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: () => _openAuditLogSheet(context),
                      child: Text(ctrl.t('audit_trail'), style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 2. Operational Triage Banners (if pending items exist)
          if (pendingUtrs > 0 || pendingMeters > 0 || breachedComplaints > 0) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.warningBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.warningBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notification_important_rounded, color: AppTheme.warning, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$pendingUtrs payments & $pendingMeters meter readings pending approval',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onJumpToTab(2), // Jump to Approvals
                    child: const Text('Review →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 3. Quick Operations Tiles (2x2 Grid)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              _QuickActionCard(
                icon: Icons.verified_rounded,
                iconBg: AppTheme.warningBg,
                iconColor: AppTheme.warning,
                title: ctrl.t('tab_approvals'),
                subtitle: '$pendingUtrs UTR · $pendingMeters Meters',
                onTap: () => onJumpToTab(2),
              ),
              _QuickActionCard(
                icon: Icons.account_balance_wallet_rounded,
                iconBg: AppTheme.successBg,
                iconColor: AppTheme.success,
                title: ctrl.t('cash_in_hand'),
                subtitle: inrFormat.format(cashInHand),
                onTap: () => onJumpToTab(3),
              ),
              _QuickActionCard(
                icon: Icons.person_search_rounded,
                iconBg: AppTheme.infoBg,
                iconColor: AppTheme.info,
                title: ctrl.t('leads_crm'),
                subtitle: '${ctrl.leads.length} Leads · $pendingTransfers Transfers',
                onTap: () => onJumpToTab(1),
              ),
              _QuickActionCard(
                icon: Icons.assignment_late_rounded,
                iconBg: AppTheme.dangerBg,
                iconColor: AppTheme.danger,
                title: 'Complaints',
                subtitle: '$openComplaints Open ($breachedComplaints SLA)',
                onTap: () => onJumpToTab(2),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 4. Properties List
          Text(
            ctrl.t('all_properties'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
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
                    '${p.city} · ₹${p.electricityRate.toStringAsFixed(0)}/kWh · Cash: ${inrFormat.format(pCash)}',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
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
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 16, color: iconColor),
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
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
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
