import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../widgets/common_widgets.dart';
import 'caretaker_cash_screen.dart';
import 'caretaker_home_screen.dart';
import 'caretaker_meters_screen.dart';
import 'caretaker_ops_screen.dart';

class CaretakerShell extends StatefulWidget {
  final AppController ctrl;
  final bool isOwnerOverride;

  const CaretakerShell({
    super.key,
    required this.ctrl,
    this.isOwnerOverride = false,
  });

  @override
  State<CaretakerShell> createState() => _CaretakerShellState();
}

class _CaretakerShellState extends State<CaretakerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final pages = [
      CaretakerHomeScreen(ctrl: c, onJumpTab: (i) => setState(() => _index = i)),
      CaretakerMetersScreen(ctrl: c),
      CaretakerCashScreen(ctrl: c),
      CaretakerOpsScreen(ctrl: c),
    ];

    return Scaffold(
      appBar: BrandAppBar(
        ctrl: c,
        subtitle: 'Ground Ops',
        showProfileAction: !widget.isOwnerOverride,
        extraActions: widget.isOwnerOverride
            ? [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    foregroundColor: c.brand.primaryColor,
                    side: BorderSide(color: c.brand.primaryColor.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => c.setOwnerGroundOps(false),
                  icon: const Icon(Icons.arrow_back_rounded, size: 15),
                  label: const Text('Owner', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 4),
              ]
            : null,
      ),
      body: c.loading ? const Center(child: CircularProgressIndicator()) : pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.task_alt_outlined),
            selectedIcon: const Icon(Icons.task_alt_rounded),
            label: c.t('tab_tasks'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bolt_outlined),
            selectedIcon: const Icon(Icons.bolt_rounded),
            label: c.t('tab_meters'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.currency_rupee_outlined),
            selectedIcon: const Icon(Icons.currency_rupee_rounded),
            label: c.t('tab_cash'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.support_agent_outlined),
            selectedIcon: const Icon(Icons.support_agent_rounded),
            label: c.t('tab_caretaker_ops'),
          ),
        ],
      ),
    );
  }
}
