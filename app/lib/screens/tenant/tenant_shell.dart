import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../widgets/common_widgets.dart';
import 'tenant_bills_screen.dart';
import 'tenant_complaints_screen.dart';
import 'tenant_home_screen.dart';
import 'tenant_more_screen.dart';

class TenantShell extends StatefulWidget {
  final AppController ctrl;
  const TenantShell({super.key, required this.ctrl});

  @override
  State<TenantShell> createState() => _TenantShellState();
}

class _TenantShellState extends State<TenantShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final pages = [
      TenantHomeScreen(ctrl: c),
      TenantBillsScreen(ctrl: c),
      TenantComplaintsScreen(ctrl: c),
      TenantMoreScreen(ctrl: c),
    ];

    return Scaffold(
      appBar: BrandAppBar(
        ctrl: c,
        subtitle: 'Resident Pass',
        showProfileAction: true,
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
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: c.t('tab_stay'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: c.t('tab_bills'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.build_circle_outlined),
            selectedIcon: const Icon(Icons.build_circle_rounded),
            label: c.t('tab_complaints'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_shared_outlined),
            selectedIcon: const Icon(Icons.folder_shared_rounded),
            label: c.t('tab_more'),
          ),
        ],
      ),
    );
  }
}
