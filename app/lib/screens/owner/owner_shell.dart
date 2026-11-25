import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../widgets/common_widgets.dart';
import '../caretaker/caretaker_shell.dart';
import '../common/profile_screen.dart';
import 'owner_approvals_screen.dart';
import 'owner_finance_screen.dart';
import 'owner_home_screen.dart';
import 'owner_properties_screen.dart';

class OwnerShell extends StatefulWidget {
  final AppController ctrl;
  const OwnerShell({super.key, required this.ctrl});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    if (c.ownerGroundOpsMode) {
      return CaretakerShell(ctrl: c, isOwnerOverride: true);
    }

    final pendingApprovals = c.payments.where((p) => p.status == 'pending_verification').length +
        c.meterReadings.where((m) => m.status == 'pending_owner').length +
        c.settlements.where((s) => s.status == 'pending_owner').length +
        c.roomTransfers.where((t) => t.status == 'pending').length;

    final pages = [
      OwnerHomeScreen(
        ctrl: c,
        onJumpToTab: (i) => setState(() => _index = i),
      ),
      OwnerPropertiesScreen(ctrl: c),
      OwnerApprovalsScreen(ctrl: c),
      OwnerFinanceScreen(ctrl: c),
      ProfileScreen(ctrl: c),
    ];

    return Scaffold(
      appBar: BrandAppBar(
        ctrl: c,
        subtitle: c.properties.isNotEmpty ? '${c.properties.length} Properties · Owner' : 'Owner View',
      ),
      body: Column(
        children: [
          OnlineStatusBanner(ctrl: c),
          Expanded(
            child: (c.loading && !c.hasLoadedWorkspaceOnce)
                ? OfflineSkeletonView(ctrl: c)
                : pages[_index],
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.space_dashboard_outlined),
            selectedIcon: const Icon(Icons.space_dashboard_rounded),
            label: c.t('tab_overview'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.hotel_outlined),
            selectedIcon: const Icon(Icons.hotel_rounded),
            label: c.t('tab_rooms'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingApprovals > 0,
              label: Text('$pendingApprovals'),
              child: const Icon(Icons.verified_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingApprovals > 0,
              label: Text('$pendingApprovals'),
              child: const Icon(Icons.verified_rounded),
            ),
            label: c.t('tab_approvals'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
            label: c.t('tab_finance'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune_rounded),
            label: c.t('tab_manage'),
          ),
        ],
      ),
    );
  }
}
