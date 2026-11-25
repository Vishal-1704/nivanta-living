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
    final activePropId = c.activeCarePropertyId;
    final activePropName = activePropId != null ? c.propertyName(activePropId) : '';
    final assignedPgName = widget.isOwnerOverride
        ? (activePropName.isNotEmpty ? '$activePropName · Caretaker View' : 'Ground Ops')
        : (c.caretakerUnassigned
            ? 'Unassigned PG'
            : (activePropName.isNotEmpty ? '$activePropName · Ops' : 'Ground Ops'));

    final pages = [
      CaretakerHomeScreen(ctrl: c, onJumpTab: (i) => setState(() => _index = i)),
      CaretakerMetersScreen(ctrl: c),
      CaretakerCashScreen(ctrl: c),
      CaretakerOpsScreen(ctrl: c),
    ];

    return Scaffold(
      appBar: BrandAppBar(
        ctrl: c,
        subtitle: assignedPgName,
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
      body: Column(
        children: [
          OnlineStatusBanner(ctrl: c),
          if (widget.isOwnerOverride && c.properties.length > 1)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppTheme.surfaceBorder)),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text('Operating PG: ',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                    ...c.properties.map((p) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(p.name, style: const TextStyle(fontSize: 11.5)),
                            selected: activePropId == p.id,
                            onSelected: (_) => c.setOwnerCareProperty(p.id),
                          ),
                        )),
                  ],
                ),
              ),
            ),
          Expanded(
            child: (c.loading && !c.hasLoadedWorkspaceOnce)
                ? OfflineSkeletonView(ctrl: c)
                : (c.caretakerUnassigned && !widget.isOwnerOverride)
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.apartment_rounded, size: 42, color: AppTheme.warning),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No PG Assigned Yet',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Ask your PG Owner to assign a specific PG property to your account under Manage -> Caretaker & Resident Logins.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: c.loadWorkspace,
                                        icon: const Icon(Icons.refresh_rounded, size: 16),
                                        label: const Text('Refresh'),
                                      ),
                                      const SizedBox(width: 10),
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
                                        onPressed: c.signOut,
                                        icon: const Icon(Icons.logout_rounded, size: 16),
                                        label: const Text('Logout'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : pages[_index],
          ),
        ],
      ),
      bottomNavigationBar: (c.caretakerUnassigned && !widget.isOwnerOverride)
          ? null
          : NavigationBar(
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
