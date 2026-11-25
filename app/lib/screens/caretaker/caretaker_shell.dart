import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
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
        subtitle: c.t('ground_ops_mode'),
        extraActions: widget.isOwnerOverride
            ? [
                InkWell(
                  onTap: () => c.setOwnerGroundOps(false),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.obsidian,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.arrow_back_rounded, size: 13, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          c.t('back_to_owner'),
                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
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
