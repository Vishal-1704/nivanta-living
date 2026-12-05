import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';
import 'tenant_profile_screen.dart';

/// Reusable Resident directory widget used both inside a drilled-down PG (`scopedPropertyId != null`)
/// and in the cross-PG `ResidentsDirectoryScreen` opened from Overview.
class ResidentsListBody extends StatefulWidget {
  final AppController ctrl;
  final String? scopedPropertyId;

  const ResidentsListBody({
    super.key,
    required this.ctrl,
    this.scopedPropertyId,
  });

  @override
  State<ResidentsListBody> createState() => _ResidentsListBodyState();
}

class _ResidentsListBodyState extends State<ResidentsListBody> {
  String _search = '';
  String _filter = 'active'; // active | dues | no_kyc | notice | past
  String? _selectedPropId;

  @override
  void initState() {
    super.initState();
    _selectedPropId = widget.scopedPropertyId;
  }

  @override
  void didUpdateWidget(covariant ResidentsListBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scopedPropertyId != widget.scopedPropertyId) {
      _selectedPropId = widget.scopedPropertyId;
    }
  }

  Future<void> _callNumber(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    await launchUrl(Uri.parse('tel:+91$clean'), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final primary = c.brand.primaryColor;
    final activePropScope = widget.scopedPropertyId ?? _selectedPropId;
    final q = _search.trim().toLowerCase();

    double dueFor(String tenancyId) => c.invoices
        .where((inv) => inv.tenancyId == tenancyId)
        .fold<double>(0, (sum, inv) => sum + inv.balanceDue);

    int docCountFor(String tenancyId) => c.documents.where((d) => d.tenancyId == tenancyId).length;

    final filtered = c.tenancies.where((t) {
      if (activePropScope != null && t.propertyId != activePropScope) return false;
      if (_filter == 'active' && t.status == 'checked_out') return false;
      if (_filter == 'dues' && (t.status == 'checked_out' || dueFor(t.id) <= 0)) return false;
      if (_filter == 'no_kyc' && (t.status == 'checked_out' || docCountFor(t.id) > 0)) return false;
      if (_filter == 'notice' && t.status != 'notice') return false;
      if (_filter == 'past' && t.status != 'checked_out') return false;
      if (q.isNotEmpty) {
        final roomStr = c.bedLabelById(t.bedId).toLowerCase();
        final propStr = c.propertyName(t.propertyId).toLowerCase();
        final match = t.tenantName.toLowerCase().contains(q) ||
            t.tenantPhone.toLowerCase().contains(q) ||
            roomStr.contains(q) ||
            propStr.contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                    hintText: 'Search name, phone, room...',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              if (widget.scopedPropertyId == null && c.properties.length > 1) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 136),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                    onPressed: () {
                      showInSheetOptionPicker<String?>(
                        context,
                        title: 'Filter by PG',
                        selectedValue: _selectedPropId,
                        options: [
                          const PickerOption<String?>(value: null, label: 'All PGs'),
                          ...c.properties.map((p) => PickerOption<String?>(
                                value: p.id,
                                label: p.name,
                                subtitle: p.city,
                              )),
                        ],
                        onSelected: (v) => setState(() => _selectedPropId = v),
                      );
                    },
                    icon: Icon(
                      Icons.apartment_rounded,
                      size: 16,
                      color: _selectedPropId != null ? primary : AppTheme.textPrimary,
                    ),
                    label: Text(
                      _selectedPropId != null ? c.propertyName(_selectedPropId!) : 'All PGs',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              for (final f in [
                ('active', 'Active'),
                ('dues', 'Pending Dues'),
                ('no_kyc', 'Missing KYC'),
                ('notice', 'On Notice'),
                ('past', 'Checked Out'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(f.$2, style: const TextStyle(fontSize: 12)),
                    selected: _filter == f.$1,
                    onSelected: (_) => setState(() => _filter = f.$1),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text('No residents match this view.', style: TextStyle(color: AppTheme.textSecondary)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final ten = filtered[i];
                    final due = dueFor(ten.id);
                    final docs = docCountFor(ten.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TenantProfileScreen(ctrl: c, tenancy: ten),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        ten.tenantName,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusPill(
                                      text: due > 0 ? 'Due ${inrFormat.format(due)}' : 'Paid ✓',
                                      color: due > 0 ? AppTheme.danger : AppTheme.success,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${c.propertyName(ten.propertyId)} · ${c.bedLabelById(ten.bedId)} · ${inrFormat.format(ten.monthlyRent)}/mo',
                                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          StatusPill(
                                            text: docs > 0 ? '$docs KYC Doc${docs == 1 ? '' : 's'}' : 'No KYC Doc',
                                            color: docs > 0 ? AppTheme.info : AppTheme.warning,
                                          ),
                                          if (ten.tenantPhone.isNotEmpty)
                                            Text(
                                              ten.tenantPhone,
                                              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (ten.tenantPhone.isNotEmpty) ...[
                                      IconButton(
                                        tooltip: 'Call',
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.call_outlined, size: 19),
                                        onPressed: () => _callNumber(ten.tenantPhone),
                                      ),
                                      IconButton(
                                        tooltip: 'WhatsApp',
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                                        padding: EdgeInsets.zero,
                                        icon: const WhatsAppIcon(size: 19, color: AppTheme.success),
                                        onPressed: () => c.shareOnWhatsApp(
                                          phone: ten.tenantPhone,
                                          message: 'Hi ${ten.tenantName}, message from ${c.brand.appName}.',
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class ResidentsDirectoryScreen extends StatelessWidget {
  final AppController ctrl;
  final String? initialPropertyId;

  const ResidentsDirectoryScreen({
    super.key,
    required this.ctrl,
    this.initialPropertyId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          initialPropertyId != null ? '${ctrl.propertyName(initialPropertyId!)} · Residents' : 'Residents & KYC',
        ),
      ),
      body: ListenableBuilder(
        listenable: ctrl,
        builder: (context, _) => ResidentsListBody(
          ctrl: ctrl,
          scopedPropertyId: initialPropertyId,
        ),
      ),
    );
  }
}
