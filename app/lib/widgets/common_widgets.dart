import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/brand/app_icon.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => Container(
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

/// Shared Change Password / PIN sheet requiring Current + New + Confirm verification.
void showChangePasswordSheet(BuildContext context, AppController ctrl) {
  final oldCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  String? localErr;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Change Password / PIN', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(
                  controller: oldCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Current Password / PIN'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New Password / PIN (min 6 chars)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirm New Password / PIN'),
                ),
                if (localErr != null) ...[
                  const SizedBox(height: 8),
                  Text(localErr!, style: const TextStyle(fontSize: 12, color: AppTheme.danger, fontWeight: FontWeight.w500)),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    final oldPass = oldCtrl.text;
                    final newPass = newCtrl.text.trim();
                    final confPass = confirmCtrl.text.trim();
                    if (oldPass.isEmpty) {
                      setS(() => localErr = 'Enter your current password / PIN.');
                      return;
                    }
                    if (newPass.length < 6) {
                      setS(() => localErr = 'New password / PIN must be at least 6 characters.');
                      return;
                    }
                    if (newPass != confPass) {
                      setS(() => localErr = 'New password and confirm password do not match.');
                      return;
                    }
                    Navigator.pop(ctx);
                    try {
                      await ctrl.changeOwnPassword(oldPassword: oldPass, newPassword: newPass);
                      if (context.mounted) showSnack(context, 'Password / PIN updated!');
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                    }
                  },
                  child: const Text('Update Password / PIN'),
                ),
              ],
            ),
          ),
        ),
      ),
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
                if (c.currentUser != null || c.hasCachedSession) ...[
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

/// Option descriptor for [showInSheetOptionPicker].
class PickerOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  const PickerOption({required this.value, required this.label, this.subtitle});
}

/// Tappable form-style field that opens an in-sheet picker instead of a root-overlay dropdown menu.
class SheetPickerField extends StatelessWidget {
  final String label;
  final String valueText;
  final VoidCallback onTap;
  final IconData? prefixIcon;

  const SheetPickerField({
    super.key,
    required this.label,
    required this.valueText,
    required this.onTap,
    this.prefixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 18) : null,
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.textSecondary),
        ),
        child: Text(
          valueText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
        ),
      ),
    );
  }
}

/// Clean bottom-sheet picker that stays safely inside modal sheet bounds and supports search.
Future<T?> showInSheetOptionPicker<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  T? selectedValue,
  ValueChanged<T>? onSelected,
  bool searchable = true,
}) {
  final searchCtrl = TextEditingController();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final q = searchCtrl.text.trim().toLowerCase();
        final filtered = q.isEmpty
            ? options
            : options.where((o) {
                return o.label.toLowerCase().contains(q) ||
                    (o.subtitle?.toLowerCase().contains(q) ?? false);
              }).toList();
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.72),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  if (searchable && options.length > 6) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: searchCtrl,
                      onChanged: (_) => setS(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Search...',
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                        isDense: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Flexible(
                    child: filtered.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(
                              child: Text('No matching options', style: TextStyle(color: AppTheme.textSecondary)),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: filtered.length,
                            separatorBuilder: (ctx, index) => const Divider(height: 1, color: AppTheme.surfaceBorder),
                            itemBuilder: (_, i) {
                              final opt = filtered[i];
                              final selected = opt.value == selectedValue;
                              return ListTile(
                                dense: true,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                selected: selected,
                                selectedTileColor: Theme.of(ctx).colorScheme.primary.withValues(alpha: 0.08),
                                title: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                subtitle: opt.subtitle != null
                                    ? Text(opt.subtitle!, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary))
                                    : null,
                                trailing: selected
                                    ? Icon(Icons.check_circle_rounded, size: 18, color: Theme.of(ctx).colorScheme.primary)
                                    : null,
                                onTap: () {
                                  Navigator.pop(ctx, opt.value);
                                  onSelected?.call(opt.value);
                                },
                              );
                            },
                          ),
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

class WhatsAppIcon extends StatelessWidget {
  final double size;
  final Color color;

  const WhatsAppIcon({
    super.key,
    this.size = 18,
    this.color = AppTheme.success,
  });

  static const String _svg =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path fill="#000000" d="M12.04 2C6.58 2 2.13 6.45 2.13 11.91c0 1.75.46 3.45 1.32 4.95L2 22l5.26-1.38a9.9 9.9 0 0 0 4.78 1.22h.01c5.46 0 9.91-4.45 9.91-9.91 0-2.65-1.03-5.14-2.9-7.01A9.82 9.82 0 0 0 12.04 2zm0 18.18h-.01a8.24 8.24 0 0 1-4.2-1.15l-.3-.18-3.12.82.83-3.04-.2-.31a8.2 8.2 0 0 1-1.26-4.4c0-4.54 3.7-8.24 8.25-8.24 2.2 0 4.27.86 5.83 2.42a8.18 8.18 0 0 1 2.42 5.82c0 4.55-3.7 8.26-8.24 8.26zm4.52-6.18c-.25-.12-1.47-.72-1.7-.8-.23-.09-.4-.13-.56.12-.17.25-.64.81-.79.97-.14.17-.29.19-.54.06-.25-.12-1.05-.39-2-1.23-.74-.66-1.24-1.47-1.38-1.72-.15-.25-.02-.38.11-.51.11-.11.25-.29.37-.43.12-.15.17-.25.25-.42.08-.17.04-.31-.02-.44-.06-.12-.56-1.35-.77-1.85-.2-.48-.41-.42-.56-.43h-.48c-.17 0-.44.06-.67.31-.23.25-.88.86-.88 2.1s.9 2.43 1.03 2.6c.12.17 1.77 2.71 4.3 3.8.6.26 1.07.41 1.44.53.6.19 1.15.16 1.59.1.48-.07 1.47-.6 1.68-1.18.21-.58.21-1.08.15-1.18-.07-.1-.23-.17-.48-.29z"/></svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      _svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
