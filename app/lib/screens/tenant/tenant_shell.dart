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
      appBar: BrandAppBar(ctrl: c, subtitle: c.t('tab_stay')),
      body: c.loading ? const Center(child: CircularProgressIndicator()) : pages[_index],
      bottomNavigationBar: SpatialFloatingDock(
        currentIndex: _index,
        onSelect: (i) => setState(() => _index = i),
        accentColor: c.brand.primaryColor,
        orbIcon: Icons.qr_code_2_rounded,
        orbTooltip: c.t('pay_upi_utr'),
        onOrbTap: () => setState(() => _index = 0),
        items: [
          (icon: Icons.confirmation_number_rounded, label: c.t('tab_stay')),
          (icon: Icons.receipt_long_rounded, label: c.t('tab_bills')),
          (icon: Icons.build_circle_outlined, label: c.t('tab_complaints')),
          (icon: Icons.folder_shared_rounded, label: c.t('tab_more')),
        ],
      ),
    );
  }
}
