import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/pg_setup_sheets.dart';

class ProfileScreen extends StatefulWidget {
  final AppController ctrl;
  const ProfileScreen({super.key, required this.ctrl});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _memberRoleFilter = 'all'; // all, caretaker, tenant
  String? _memberPropertyFilter;
  String? _memberLocationFilter;
  String _memberSearch = '';

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final primary = c.brand.primaryColor;
    final displayName = c.userFullName.trim().isNotEmpty
        ? c.userFullName.trim()
        : (c.userPhone.isNotEmpty ? c.userPhone : 'User');
    final avatarChar = displayName.substring(0, 1).toUpperCase();
    final orgName = c.org?.name ?? c.brand.appName;
    final isOwner = c.role == 'owner';
    final roleLabel = isOwner ? 'Owner / Admin' : (c.role == 'caretaker' ? 'Caretaker' : 'Resident');

    return Scaffold(
      backgroundColor: AppTheme.daylightCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // User Header Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: AppTheme.obsidianMetalCard(primary),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: primary.withValues(alpha: 0.12),
                    child: Text(
                      avatarChar,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: primary),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${c.userPhone.isNotEmpty ? c.userPhone : orgName}${c.userRecoveryEmail.isNotEmpty ? ' · ${c.userRecoveryEmail}' : ''}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        StatusPill(text: '$roleLabel · $orgName', color: primary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (isOwner) ...[

              // Properties & Rooms Setup (Moved out of daily Rooms browse screen)
              _buildSectionHeader('PROPERTIES & ROOMS SETUP'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.surfaceBorder),
                ),
                child: Column(
                  children: [
                    if (c.properties.isEmpty)
                      const ListTile(
                        title: Text('No properties added yet', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                        subtitle: Text('Add your first PG property, then generate rooms & beds.', style: TextStyle(fontSize: 12)),
                      )
                    else
                      ...c.properties.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final p = entry.value;
                        final roomCount = c.rooms.where((r) => r.propertyId == p.id).length;
                        final bedCount = c.beds.where((b) => b.propertyId == p.id).length;
                        return Column(
                          children: [
                            if (idx > 0) const Divider(height: 1, color: AppTheme.surfaceBorder),
                            ListTile(
                              leading: Icon(Icons.apartment_rounded, color: primary),
                              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              subtitle: Text(
                                '${p.city} · ₹${p.electricityRate.toStringAsFixed(0)}/kWh · ${p.defaultGraceDays}d grace · $roomCount rooms ($bedCount beds)',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                              onTap: () => showEditPropertySettingsSheet(context, c, p),
                              trailing: Wrap(
                                spacing: 2,
                                children: [
                                  IconButton(
                                    tooltip: 'Edit PG Rate & Grace Buffer',
                                    icon: const Icon(Icons.tune_rounded, size: 18),
                                    onPressed: () => showEditPropertySettingsSheet(context, c, p),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => showAddRoomSheet(context, c, initialPropertyId: p.id),
                                    icon: const Icon(Icons.add_rounded, size: 16),
                                    label: const Text('Room'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }),
                    const Divider(height: 1, color: AppTheme.surfaceBorder),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => showAddPropertySheet(context, c),
                          icon: const Icon(Icons.add_business_rounded, size: 18),
                          label: const Text('Add New PG Property'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Staff & Accounts Management
              _buildSectionHeader('CARETAKER & RESIDENT LOGINS'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.surfaceBorder),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.person_add_alt_1_rounded, color: primary),
                      title: const Text('Add Caretaker or Tenant Login', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                      subtitle: Text(
                        '${c.members.where((m) => m.role == 'caretaker').length} Caretakers · ${c.members.where((m) => m.role == 'tenant').length} Tenants',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: TextButton.icon(
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add'),
                        onPressed: () => _openInviteMemberSheet(context),
                      ),
                    ),
                    if (c.members.any((m) => m.role != 'owner')) ...[
                      const Divider(height: 1, color: AppTheme.surfaceBorder),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              onChanged: (v) => setState(() => _memberSearch = v),
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.search_rounded, size: 18),
                                hintText: 'Filter logins by name, phone, PG or city...',
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final r in [
                                    ('all', 'All'),
                                    ('caretaker', 'Caretakers'),
                                    ('tenant', 'Tenants'),
                                  ])
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(r.$2, style: const TextStyle(fontSize: 11.5)),
                                        selected: _memberRoleFilter == r.$1,
                                        onSelected: (_) => setState(() => _memberRoleFilter = r.$1),
                                      ),
                                    ),
                                  if (c.properties.map((p) => p.city.trim()).where((s) => s.isNotEmpty).toSet().length > 1)
                                    ...c.properties
                                        .map((p) => p.city.trim())
                                        .where((s) => s.isNotEmpty)
                                        .toSet()
                                        .map((city) => Padding(
                                              padding: const EdgeInsets.only(right: 6),
                                              child: FilterChip(
                                                label: Text(city, style: const TextStyle(fontSize: 11.5)),
                                                selected: _memberLocationFilter == city,
                                                onSelected: (sel) => setState(() {
                                                  _memberLocationFilter = sel ? city : null;
                                                  if (sel && _memberPropertyFilter != null) {
                                                    final pCity = c.propertyCity(_memberPropertyFilter).trim().toLowerCase();
                                                    if (pCity != city.toLowerCase()) _memberPropertyFilter = null;
                                                  }
                                                }),
                                              ),
                                            )),
                                  if (c.properties.length > 1)
                                    ...c.properties.map((p) => Padding(
                                          padding: const EdgeInsets.only(right: 6),
                                          child: FilterChip(
                                            label: Text(p.name, style: const TextStyle(fontSize: 11.5)),
                                            selected: _memberPropertyFilter == p.id,
                                            onSelected: (sel) => setState(() => _memberPropertyFilter = sel ? p.id : null),
                                          ),
                                        )),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    ...c.members.where((m) {
                      if (m.role == 'owner') return false;
                      if (_memberRoleFilter != 'all' && m.role != _memberRoleFilter) return false;
                      final activeTen = m.role == 'tenant'
                          ? c.tenancies.where((t) => t.tenantUserId == m.userId && t.status != 'checked_out').firstOrNull
                          : null;
                      final effPropId = m.assignedPropertyId ?? activeTen?.propertyId;
                      final effProp = c.propertyById(effPropId);
                      if (_memberPropertyFilter != null && effPropId != _memberPropertyFilter) return false;
                      if (_memberLocationFilter != null &&
                          (effProp?.city.trim().toLowerCase() ?? '') != _memberLocationFilter!.toLowerCase()) {
                        return false;
                      }
                      final mq = _memberSearch.trim().toLowerCase();
                      if (mq.isNotEmpty) {
                        final hay = '${m.fullName} ${m.phone} ${effProp?.name ?? ''} ${effProp?.city ?? ''} ${effPropId ?? ''}'
                            .toLowerCase();
                        if (!hay.contains(mq)) return false;
                      }
                      return true;
                    }).map((m) {
                      final activeTen = m.role == 'tenant'
                          ? c.tenancies.where((t) => t.tenantUserId == m.userId && t.status != 'checked_out').firstOrNull
                          : null;
                      final effPropId = m.assignedPropertyId ?? activeTen?.propertyId;
                      final effProp = c.propertyById(effPropId);
                      final assignedPg = effProp != null
                          ? (effProp.city.isNotEmpty ? '${effProp.name} · ${effProp.city}' : effProp.name)
                          : null;
                      final isCaretaker = m.role == 'caretaker';
                      return Column(
                        children: [
                          const Divider(height: 1, color: AppTheme.surfaceBorder),
                          ListTile(
                            title: Text(
                              '${m.fullName.isEmpty ? m.phone : m.fullName} · ${m.role[0].toUpperCase()}${m.role.substring(1)}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeTen != null
                                      ? 'Phone: ${m.phone} · ${c.bedLabelById(activeTen.bedId)}'
                                      : 'Phone: ${m.phone}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                if (isCaretaker || assignedPg != null) ...[
                                  const SizedBox(height: 4),
                                  StatusPill(
                                    text: assignedPg != null ? 'PG: $assignedPg' : 'No PG Assigned',
                                    color: assignedPg != null ? primary : AppTheme.warning,
                                  ),
                                ],
                              ],
                            ),
                            trailing: Wrap(
                              spacing: 2,
                              children: [
                                if (isCaretaker && c.properties.isNotEmpty)
                                  TextButton(
                                    onPressed: () => _openReassignPropertyDialog(context, m),
                                    child: const Text('Assign PG', style: TextStyle(fontSize: 12)),
                                  ),
                                TextButton(
                                  onPressed: () => _openResetMemberPassDialog(context, m.userId, m.fullName),
                                  child: const Text('Reset PIN', style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // One-Time Setup & Security collapsed cleanly so daily Manage stays uncluttered
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.surfaceBorder),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: const Icon(Icons.settings_outlined, color: AppTheme.textSecondary),
                    title: const Text('UPI QR, Docs & Caretaker Mode',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('UPI QR, notice rules, KYC docs, password & email',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    children: [
                      const Divider(height: 1, color: AppTheme.surfaceBorder),
                      SwitchListTile(
                        secondary: Icon(Icons.engineering_rounded, color: primary),
                        title: const Text('Caretaker Work Mode',
                            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        subtitle: const Text('Operate one PG directly as caretaker',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        value: c.ownerGroundOpsMode,
                        activeThumbColor: primary,
                        onChanged: (val) => c.setOwnerGroundOps(val),
                      ),
                      const Divider(height: 1, color: AppTheme.surfaceBorder),
                      ListTile(
                        leading: Icon(Icons.qr_code_2_rounded, color: primary),
                        title: const Text('UPI QR & Notice Rules',
                            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        subtitle: Text(
                          'UPI: ${c.org?.ownerUpiId.isNotEmpty == true ? c.org!.ownerUpiId : "Not set"} · QR ${c.org?.ownerUpiQrUrl.isNotEmpty == true ? "Uploaded ✓" : "Missing"}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                        onTap: () => _openBrandingAndQrSheet(context),
                      ),
                      const Divider(height: 1, color: AppTheme.surfaceBorder),
                      ListTile(
                        leading: Icon(Icons.upload_file_rounded, color: primary),
                        title: const Text('Agreement & KYC Documents',
                            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        subtitle: Text('${c.documents.length} documents saved',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                        onTap: () => _openUploadDocumentSheet(context),
                      ),
                      const Divider(height: 1, color: AppTheme.surfaceBorder),
                      ListTile(
                        leading: const Icon(Icons.lock_outline_rounded, color: AppTheme.textSecondary),
                        title: const Text('Change My Password / PIN',
                            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                        onTap: () => _showChangePasswordDialog(context),
                      ),
                      const Divider(height: 1, color: AppTheme.surfaceBorder),
                      ListTile(
                        leading: const Icon(Icons.email_outlined, color: AppTheme.textSecondary),
                        title: const Text('Recovery Email (Setup)',
                            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        subtitle: Text(
                          c.userRecoveryEmail.isEmpty ? 'Not set' : c.userRecoveryEmail,
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                        onTap: () => _showRecoveryEmailDialog(context),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Session card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.surfaceBorder),
              ),
              child: Column(
                children: [
                  if (!isOwner) ...[
                    ListTile(
                      leading: const Icon(Icons.lock_outline_rounded, color: AppTheme.textSecondary),
                      title: const Text('Change My Password / PIN',
                          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                      onTap: () => _showChangePasswordDialog(context),
                    ),
                    const Divider(height: 1, color: AppTheme.surfaceBorder),
                    ListTile(
                      leading: const Icon(Icons.email_outlined, color: AppTheme.textSecondary),
                      title: const Text('Recovery Email', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                      subtitle: Text(
                        c.userRecoveryEmail.isEmpty ? 'Not set' : c.userRecoveryEmail,
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                      onTap: () => _showRecoveryEmailDialog(context),
                    ),
                    const Divider(height: 1, color: AppTheme.surfaceBorder),
                  ],
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: AppTheme.danger),
                    title: const Text(
                      'Logout',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.danger),
                    ),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Logout'),
                          content: const Text('Sign out from this device?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Logout'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        if (context.mounted && Navigator.canPop(context)) Navigator.pop(context);
                        await c.signOut();
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Center(
              child: Text(
                'Nivanta Living Operations Platform · v2.2.0+1\nClient: ${c.brand.appName}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, height: 1.4),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _openBrandingAndQrSheet(BuildContext context) {
    final c = widget.ctrl;
    final nameCtrl = TextEditingController(text: c.org?.name ?? c.brand.appName);
    final upiCtrl = TextEditingController(text: c.org?.ownerUpiId ?? '');
    final noticeCtrl = TextEditingController(text: '${c.org?.defaultNoticeDays ?? 30}');
    final lockedHex = c.org?.primaryColor ?? '#4F46E5';
    Uint8List? qrBytes;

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
                  const Text('UPI QR & Notice Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'PG Brand Name')),
                  const SizedBox(height: 10),
                  TextField(controller: upiCtrl, decoration: const InputDecoration(labelText: 'Owner UPI ID (VPA)')),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noticeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Default Notice Period (Days)'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Brand color & white-label theme are locked after registration (DB-managed).',
                    style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Upload Owner UPI QR Image');
                      if (b != null) setS(() => qrBytes = b);
                    },
                    icon: Icon(qrBytes != null ? Icons.check_circle : Icons.qr_code_2_rounded),
                    label: Text(qrBytes != null ? 'UPI QR Selected ✓' : 'Upload UPI QR Image'),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await c.updateOrgBranding(
                        name: nameCtrl.text,
                        upiId: upiCtrl.text,
                        primaryHex: lockedHex,
                        noticeDays: int.tryParse(noticeCtrl.text) ?? 30,
                        upiQrBytes: qrBytes,
                      );
                      if (context.mounted) showSnack(context, 'UPI & PG settings updated!');
                    },
                    child: const Text('Save Settings'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openUploadDocumentSheet(BuildContext context) {
    final c = widget.ctrl;
    if (c.properties.isEmpty) return;
    String docType = 'agreement';
    String? tenancyId = c.tenancies.isNotEmpty ? c.tenancies.first.id : null;
    final titleCtrl = TextEditingController();
    Uint8List? docBytes;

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
                  const Text('Upload Agreement / KYC Doc', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  const Text('Document Type',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      ('agreement', 'Rental Agreement'),
                      ('kyc_meta', 'Tenant KYC'),
                      ('house_rules', 'House Rules'),
                      ('other', 'Other / Police'),
                    ].map((item) {
                      return ChoiceChip(
                        label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                        selected: docType == item.$1,
                        onSelected: (_) => setS(() => docType = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  if (c.tenancies.isNotEmpty) ...[
                    SheetPickerField(
                      label: 'Resident (Optional)',
                      valueText: tenancyId == null
                          ? 'General PG Document'
                          : (c.tenancies.where((t) => t.id == tenancyId).firstOrNull?.tenantName ?? 'General PG Document'),
                      onTap: () => showInSheetOptionPicker<String?>(
                        ctx,
                        title: 'Link to Resident',
                        selectedValue: tenancyId,
                        options: [
                          const PickerOption<String?>(value: null, label: 'General PG Document'),
                          ...c.tenancies.map((t) => PickerOption<String?>(
                                value: t.id,
                                label: t.tenantName,
                                subtitle: c.bedLabelById(t.bedId),
                              )),
                        ],
                        onSelected: (v) => setS(() => tenancyId = v),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Document Title')),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Attach Document Photo');
                      if (b != null) setS(() => docBytes = b);
                    },
                    icon: Icon(docBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                    label: Text(docBytes != null ? 'Document Attached ✓' : 'Select / Capture Document'),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: docBytes == null
                        ? null
                        : () async {
                            Navigator.pop(ctx);
                            await c.uploadDocument(
                              propertyId: c.properties.first.id,
                              tenancyId: tenancyId,
                              docType: docType,
                              title: titleCtrl.text.trim().isEmpty ? docType : titleCtrl.text,
                              fileBytes: docBytes!,
                            );
                            if (context.mounted) showSnack(context, 'Document saved!');
                          },
                    child: const Text('Upload Document'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openInviteMemberSheet(BuildContext context) {
    final c = widget.ctrl;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String role = 'caretaker';
    if (c.properties.isEmpty) {
      showSnack(context, 'Add a PG Property first before inviting a Caretaker or Tenant.', isError: true);
      return;
    }
    String propId = c.properties.first.id;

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
                  const Text('Add Caretaker or Tenant Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  const Text('Role',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: const [
                      ('caretaker', 'Caretaker (Assigned PG Only)'),
                      ('tenant', 'Tenant (Resident)'),
                    ].map((item) {
                      return ChoiceChip(
                        label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                        selected: role == item.$1,
                        onSelected: (_) => setS(() => role = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  if (c.properties.length <= 3) ...[
                    const Text('Assigned PG Property *',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: c.properties
                          .map((p) => ChoiceChip(
                                label: Text(p.name, style: const TextStyle(fontSize: 12)),
                                selected: propId == p.id,
                                onSelected: (_) => setS(() => propId = p.id),
                              ))
                          .toList(),
                    ),
                  ] else
                    SheetPickerField(
                      label: 'Assigned PG Property *',
                      valueText: c.propertyName(propId),
                      onTap: () => showInSheetOptionPicker<String>(
                        ctx,
                        title: 'Select Assigned PG Property',
                        selectedValue: propId,
                        options: c.properties
                            .map((p) => PickerOption<String>(value: p.id, label: p.name, subtitle: p.city))
                            .toList(),
                        onSelected: (v) => setS(() => propId = v),
                      ),
                    ),
                  const SizedBox(height: 10),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: '10-Digit Mobile Number'),
                ),
                const SizedBox(height: 8),
                TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email (Optional)')),
                const SizedBox(height: 8),
                TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'Initial PIN / Password')),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await c.manageTeamMember(
                        action: 'create',
                        memberRole: role,
                        fullName: nameCtrl.text,
                        phone: phoneCtrl.text,
                        email: emailCtrl.text,
                        password: passCtrl.text,
                        assignedPropertyId: propId,
                      );
                      if (context.mounted) showSnack(context, 'Login account created!');
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString(), isError: true);
                    }
                  },
                  child: const Text('Create Login'),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  void _openReassignPropertyDialog(BuildContext context, PgMember m) {
    final c = widget.ctrl;
    if (c.properties.isEmpty) return;
    String selectedProp = (m.assignedPropertyId != null && c.properties.any((p) => p.id == m.assignedPropertyId))
        ? m.assignedPropertyId!
        : c.properties.first.id;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Assign PG · ${m.fullName.isEmpty ? m.phone : m.fullName}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (c.properties.length <= 3)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: c.properties
                        .map((p) => ChoiceChip(
                              label: Text(p.name, style: const TextStyle(fontSize: 12.5)),
                              selected: selectedProp == p.id,
                              onSelected: (_) => setS(() => selectedProp = p.id),
                            ))
                        .toList(),
                  )
                else
                  SheetPickerField(
                    label: 'Assigned PG Property',
                    valueText: c.propertyName(selectedProp),
                    onTap: () => showInSheetOptionPicker<String>(
                      ctx,
                      title: 'Select Assigned PG Property',
                      selectedValue: selectedProp,
                      options: c.properties
                          .map((p) => PickerOption<String>(value: p.id, label: p.name, subtitle: p.city))
                          .toList(),
                      onSelected: (v) => setS(() => selectedProp = v),
                    ),
                  ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await c.reassignMemberProperty(
                        userId: m.userId,
                        memberRole: m.role,
                        propertyId: selectedProp,
                      );
                      if (context.mounted) showSnack(context, 'Caretaker assigned to PG!');
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString(), isError: true);
                    }
                  },
                  child: const Text('Save Assignment'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openResetMemberPassDialog(BuildContext context, String userId, String name) {
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reset PIN · ${name.isEmpty ? 'Member' : name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'New Password / PIN')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (passCtrl.text.trim().length < 6) return;
              Navigator.pop(ctx);
              try {
                await widget.ctrl.manageTeamMember(
                  action: 'reset_password',
                  targetUserId: userId,
                  password: passCtrl.text,
                );
                if (context.mounted) showSnack(context, 'PIN updated!');
              } catch (e) {
                if (context.mounted) showSnack(context, e.toString(), isError: true);
              }
            },
            child: const Text('Update PIN'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change My Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New Password / PIN (min 6 chars)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final pass = passCtrl.text.trim();
              if (pass.length < 6) return;
              Navigator.pop(ctx);
              await widget.ctrl.changeOwnPassword(pass);
              if (context.mounted) showSnack(context, 'Password updated!');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showRecoveryEmailDialog(BuildContext context) {
    final emCtrl = TextEditingController(text: widget.ctrl.userRecoveryEmail);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recovery Email', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: emCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email Address'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await widget.ctrl.updateRecoveryEmail(emCtrl.text);
              if (context.mounted) showSnack(context, 'Recovery email saved!');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
