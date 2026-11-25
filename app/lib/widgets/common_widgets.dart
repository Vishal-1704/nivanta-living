import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/app_controller.dart';
import '../core/theme.dart';
import '../screens/common/profile_screen.dart';

final NumberFormat inrFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

const TextStyle tabularNumStyle = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
);

/// Clean Daylight Enterprise Top App Bar
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  final AppController ctrl;
  final String subtitle;
  final List<Widget>? extraActions;
  final bool showProfileAction;

  const BrandAppBar({
    super.key,
    required this.ctrl,
    required this.subtitle,
    this.extraActions,
    this.showProfileAction = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: const BoxDecoration(
          color: AppTheme.daylightCanvas,
          border: Border(bottom: BorderSide(color: AppTheme.surfaceBorder)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: ctrl.brand.primaryColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                ctrl.brand.appName.isNotEmpty ? ctrl.brand.appName[0].toUpperCase() : 'N',
                style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 15),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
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
            ),
            if (extraActions != null) ...extraActions!,
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: ctrl.t('refresh'),
              onPressed: ctrl.loading ? null : ctrl.loadWorkspace,
              icon: const Icon(Icons.refresh_rounded, size: 20, color: AppTheme.textPrimary),
            ),
            if (showProfileAction)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Account & Logout',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Account & Settings')),
                        body: ProfileScreen(ctrl: ctrl),
                      ),
                    ),
                  );
                },
                icon: CircleAvatar(
                  radius: 14,
                  backgroundColor: ctrl.brand.primaryColor.withValues(alpha: 0.12),
                  child: Icon(Icons.person_rounded, size: 17, color: ctrl.brand.primaryColor),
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
                  width: 28,
                  height: 28,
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
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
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
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w500)),
      backgroundColor: isError ? AppTheme.danger : AppTheme.textPrimary,
    ),
  );
}

/// Global connectivity & background sync bar.
/// Shows immediately whenever device is offline or outbox updates are awaiting sync.
class OnlineStatusBanner extends StatelessWidget {
  final AppController ctrl;
  const OnlineStatusBanner({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.isOnline && ctrl.pendingOutboxCount == 0 && !ctrl.syncingOutbox) {
      return const SizedBox.shrink();
    }

    final isOffline = !ctrl.isOnline;
    final bg = isOffline ? AppTheme.dangerBg : AppTheme.infoBg;
    final fg = isOffline ? AppTheme.danger : AppTheme.info;
    final msg = isOffline
        ? (ctrl.pendingOutboxCount > 0
            ? 'Offline · ${ctrl.pendingOutboxCount} update(s) queued to sync'
            : 'No internet · App needs connection to update PG data')
        : (ctrl.syncingOutbox
            ? 'Syncing ${ctrl.pendingOutboxCount} queued update(s)...'
            : '${ctrl.pendingOutboxCount} update(s) pending sync');

    return Material(
      color: bg,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: fg.withValues(alpha: 0.25))),
        ),
        child: Row(
          children: [
            Icon(
              isOffline ? Icons.wifi_off_rounded : Icons.cloud_sync_rounded,
              size: 16,
              color: fg,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                foregroundColor: fg,
              ),
              onPressed: ctrl.syncingOutbox
                  ? null
                  : () async {
                      final ok = await ctrl.pingServer();
                      if (ok) {
                        await ctrl.flushOutbox();
                        await ctrl.loadWorkspace(quiet: true);
                      }
                    },
              child: const Text('Retry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zomato-style animated shimmer skeleton shown during cold boot or when server ping fails before first load.
class OfflineSkeletonView extends StatefulWidget {
  final AppController ctrl;
  const OfflineSkeletonView({super.key, required this.ctrl});

  @override
  State<OfflineSkeletonView> createState() => _OfflineSkeletonViewState();
}

class _OfflineSkeletonViewState extends State<OfflineSkeletonView> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _box(double width, double height, {double radius = 12}) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, _) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Color.lerp(const Color(0xFFE2E8F0), const Color(0xFFF1F5F9), _pulse.value),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final offline = !c.isOnline;

    return SafeArea(
      child: Column(
        children: [
          OnlineStatusBanner(ctrl: c),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (offline)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.dangerBorder),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppTheme.dangerBg,
                          child: Icon(Icons.cloud_off_rounded, color: AppTheme.danger, size: 20),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Server Ping Failed', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              SizedBox(height: 2),
                              Text(
                                'Needs active internet to load your PG dashboard.',
                                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: () async {
                            final ok = await c.pingServer();
                            if (ok) await c.loadWorkspace();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                // Top Pulse Card Skeleton
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [_box(110, 14), _box(72, 22, radius: 999)],
                      ),
                      const SizedBox(height: 16),
                      _box(160, 28),
                      const SizedBox(height: 14),
                      _box(double.infinity, 10),
                      const SizedBox(height: 16),
                      _box(double.infinity, 42),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // 2x2 Grid Skeleton
                Row(
                  children: [
                    Expanded(child: _box(double.infinity, 90, radius: 16)),
                    const SizedBox(width: 10),
                    Expanded(child: _box(double.infinity, 90, radius: 16)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _box(double.infinity, 90, radius: 16)),
                    const SizedBox(width: 10),
                    Expanded(child: _box(double.infinity, 90, radius: 16)),
                  ],
                ),
                const SizedBox(height: 14),
                _box(double.infinity, 74, radius: 16),
                const SizedBox(height: 10),
                _box(double.infinity, 74, radius: 16),
                if (c.currentUser != null) ...[
                  const SizedBox(height: 18),
                  TextButton.icon(
                    onPressed: c.signOut,
                    icon: const Icon(Icons.logout_rounded, size: 16, color: AppTheme.danger),
                    label: const Text('Logout', style: TextStyle(color: AppTheme.danger)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
