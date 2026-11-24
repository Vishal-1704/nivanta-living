import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/app_controller.dart';
import '../core/l10n.dart';
import '../core/theme.dart';

final NumberFormat inrFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

const TextStyle tabularNumStyle = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
);

/// Signature One UI 9.5 "Now Bar" + Spatial Tactile Header
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  final AppController ctrl;
  final String subtitle;
  final List<Widget>? extraActions;

  const BrandAppBar({
    super.key,
    required this.ctrl,
    required this.subtitle,
    this.extraActions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  String _nowBarText() {
    if (ctrl.role == 'owner' && !ctrl.ownerGroundOpsMode) {
      final utrs = ctrl.payments.where((p) => p.status == 'pending_verification').length;
      final meters = ctrl.meterReadings.where((m) => m.status == 'pending_owner').length;
      return '${utrs}U · ${meters}M';
    } else if (ctrl.role == 'caretaker' || ctrl.ownerGroundOpsMode) {
      final tickets = ctrl.complaints.where((c) => c.status != 'resolved').length;
      return '$tickets OPS';
    } else {
      return 'LIVE';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        color: AppTheme.stoneCanvas,
        child: Row(
          children: [
            // Brand Badge + Title
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.obsidian,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ctrl.brand.primaryColor, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                ctrl.brand.appName.isNotEmpty ? ctrl.brand.appName[0].toUpperCase() : 'N',
                style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 15),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ctrl.brand.appName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.ink,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            // One UI 9.5 "Now Bar" Live Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.obsidian,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: ctrl.brand.primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _nowBarText(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (extraActions != null) ...extraActions!,
            InkWell(
              onTap: ctrl.toggleLanguage,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.warmBorder),
                ),
                child: Text(
                  ctrl.lang == AppLang.en ? 'हिंदी' : 'EN',
                  style: const TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w800, fontSize: 11),
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: ctrl.t('refresh'),
              onPressed: ctrl.loading ? null : ctrl.loadWorkspace,
              icon: const Icon(Icons.refresh_rounded, size: 19, color: AppTheme.ink),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: ctrl.t('logout'),
              onPressed: ctrl.signOut,
              icon: const Icon(Icons.logout_rounded, size: 19, color: AppTheme.ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating Obsidian Glass Dock with Centered Brand Action Orb
class SpatialFloatingDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<({IconData icon, String label})> items;
  final Color accentColor;
  final IconData orbIcon;
  final String orbTooltip;
  final VoidCallback onOrbTap;

  const SpatialFloatingDock({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.items,
    required this.accentColor,
    required this.orbIcon,
    required this.orbTooltip,
    required this.onOrbTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppTheme.obsidian.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.obsidian.withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildTab(0),
              _buildTab(1),
              Tooltip(
                message: orbTooltip,
                child: InkWell(
                  onTap: onOrbTap,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.45),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(orbIcon, color: Colors.white, size: 22),
                  ),
                ),
              ),
              _buildTab(2),
              _buildTab(3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(int idx) {
    final active = currentIndex == idx;
    final item = items[idx];
    return InkWell(
      onTap: () => onSelect(idx),
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              item.icon,
              size: 20,
              color: active ? Colors.white : Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? Colors.white : Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 15, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String text;
  final Color color;

  const StatusPill({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

void showImagePreviewDialog(BuildContext context, String imageUrl, String title) {
  showDialog(
    context: context,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          if (imageUrl.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Text('No image attached'),
            )
          else
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: Image.network(imageUrl, fit: BoxFit.contain),
              ),
            ),
        ],
      ),
    ),
  );
}

void showSnack(BuildContext context, String msg, {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
      backgroundColor: isError ? AppTheme.danger : AppTheme.obsidian,
    ),
  );
}
