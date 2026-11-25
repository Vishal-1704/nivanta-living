import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class CaretakerHomeScreen extends StatelessWidget {
  final AppController ctrl;
  final ValueChanged<int> onJumpTab;

  const CaretakerHomeScreen({super.key, required this.ctrl, required this.onJumpTab});

  @override
  Widget build(BuildContext context) {
    final openComp = ctrl.complaints.where((k) => k.status != 'resolved').length;
    final breached = ctrl.complaints.where((k) => k.isSlaBreached).length;
    final expectedVisitors = ctrl.visitors.where((v) => v.status == 'expected').length;
    final cashInHand = ctrl.cashInHandForProperty(ctrl.assignedPropertyId);

    return RefreshIndicator(
      onRefresh: ctrl.loadWorkspace,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Daylight Enterprise Shift Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppTheme.obsidianMetalCard(ctrl.brand.primaryColor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ctrl.t('ground_ops_mode').toUpperCase(),
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                      ),
                    ),
                    StatusPill(text: '${ctrl.rooms.length} ROOMS', color: ctrl.brand.primaryColor),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ctrl.t('cash_in_hand'),
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w400),
                ),
                const SizedBox(height: 2),
                Text(
                  inrFormat.format(cashInHand),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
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
                          backgroundColor: ctrl.brand.primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => onJumpTab(1),
                        icon: const Icon(Icons.camera_alt_rounded, size: 16),
                        label: Text(ctrl.t('tab_meters')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimary,
                          side: const BorderSide(color: AppTheme.surfaceBorder),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => onJumpTab(2),
                        icon: const Icon(Icons.add_card_rounded, size: 16),
                        label: Text(ctrl.t('tab_cash')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2x2 Bento Quick-Action Tiles
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              KpiCard(
                label: ctrl.t('tab_complaints'),
                value: '$openComp ($breached SLA)',
                color: openComp > 0 ? AppTheme.danger : AppTheme.success,
                icon: Icons.build_rounded,
              ),
              KpiCard(
                label: ctrl.t('visitor_register'),
                value: '$expectedVisitors Expected',
                color: AppTheme.info,
                icon: Icons.badge_rounded,
              ),
            ],
          ),

          const SizedBox(height: 16),
          Text(
            ctrl.t('tab_tasks'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.electric_meter_rounded, color: ctrl.brand.primaryColor),
                  title: Text(ctrl.t('submit_for_owner'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${ctrl.rooms.length} rooms tracked with photo proof'),
                  trailing: const Icon(Icons.north_east_rounded, size: 18),
                  onTap: () => onJumpTab(1),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.payments_outlined, color: AppTheme.success),
                  title: Text('${ctrl.t('log_cash_rent')} / ${ctrl.t('log_expense')}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  trailing: const Icon(Icons.north_east_rounded, size: 18),
                  onTap: () => onJumpTab(2),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.people_outline_rounded, color: AppTheme.warning),
                  title: Text('${ctrl.t('visitor_register')} ($expectedVisitors)',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  trailing: const Icon(Icons.north_east_rounded, size: 18),
                  onTap: () => onJumpTab(3),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Text(
            ctrl.lang == AppLang.hi ? 'हाल की मीटर रीडिंग' : 'Recent Sub-Meter Submissions',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          ...ctrl.meterReadings.take(6).map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text('${ctrl.roomLabel(m.roomId)} · ${m.units.toStringAsFixed(0)} kWh',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${inrFormat.format(m.perTenantShare)}/bed (${m.occupiedCount} occupied)'),
                    trailing: StatusPill(
                      text: m.status == 'published' ? 'Published ✓' : 'Pending Owner',
                      color: m.status == 'published' ? AppTheme.success : AppTheme.warning,
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
