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
                    ...c.members.where((m) => m.role != 'owner').map((m) {
                      final assignedPg = m.assignedPropertyId != null
                          ? c.properties.where((p) => p.id == m.assignedPropertyId).firstOrNull?.name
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
                                Text('Phone: ${m.phone}', style: const TextStyle(fontSize: 12)),
                                if (isCaretaker) ...[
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
                    title: const Text('One-Time Brand, Docs & Caretaker Mode',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('UPI QR, brand rules, storefront, password & email',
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
                        title: const Text('UPI QR, PG Brand & Rules',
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
                        leading: Icon(Icons.public_rounded, color: primary),
                        title: const Text('Public PG Storefront',
                            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        subtitle: const Text('Preview & share vacant rooms on WhatsApp',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        trailing: const Icon(Icons.north_east_rounded, size: 18, color: AppTheme.textSecondary),
                        onTap: () => _openPublicPgPreview(context),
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
    String selectedHex = c.org?.primaryColor ?? '#4F46E5';
    Uint8List? qrBytes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('PG Brand, UPI & Notice Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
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
                const SizedBox(height: 12),
                const Text('Brand Color', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: AppTheme.whiteLabelPresets.map((preset) {
                    final hex = preset['hex'] as String;
                    final col = preset['color'] as Color;
                    final selected = selectedHex.toUpperCase() == hex.toUpperCase();
                    return GestureDetector(
                      onTap: () => setS(() => selectedHex = hex),
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: col,
                        child: selected ? const Icon(Icons.check, color: Colors.white, size: 17) : null,
                      ),
                    );
                  }).toList(),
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
                      primaryHex: selectedHex,
                      noticeDays: int.tryParse(noticeCtrl.text) ?? 30,
                      upiQrBytes: qrBytes,
                    );
                    if (context.mounted) showSnack(context, 'PG brand & UPI settings updated!');
                  },
                  child: const Text('Save Settings'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPublicPgPreview(BuildContext context) {
    final c = widget.ctrl;
    final vacantBeds = c.beds.where((b) => b.status == 'vacant').length;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.daylightCanvas,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: AppTheme.obsidianMetalCard(c.brand.primaryColor),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusPill(text: 'PUBLIC PG STOREFRONT', color: c.brand.primaryColor),
                  const SizedBox(height: 8),
                  Text(c.brand.appName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    '${c.properties.map((p) => p.city).toSet().join(" · ")} · $vacantBeds Beds Available Now',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...c.properties.map((p) {
              final pRooms = c.rooms.where((r) => r.propertyId == p.id).toList();
              final pVac = c.beds.where((b) => b.propertyId == p.id && b.status == 'vacant').length;
              final minRent = pRooms.isEmpty ? 8000.0 : pRooms.map((r) => r.defaultRent).reduce((a, b) => a < b ? a : b);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${p.address} · From ${inrFormat.format(minRent)}/mo'),
                    trailing: StatusPill(text: '$pVac Vacant', color: AppTheme.info),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                c.shareOnWhatsApp(
                  phone: '',
                  message:
                      'Check out ${c.brand.appName} (${c.properties.length} properties, $vacantBeds beds open). Transparent sub-meter billing & direct UPI rent.',
                );
              },
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share PG Listing on WhatsApp'),
            ),
          ],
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
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Upload Agreement / KYC Doc', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: docType,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'agreement', child: Text('PG Rental Agreement')),
                  DropdownMenuItem(value: 'kyc_meta', child: Text('Tenant ID / KYC')),
                  DropdownMenuItem(value: 'house_rules', child: Text('House Rules PDF/Photo')),
                  DropdownMenuItem(value: 'other', child: Text('Other / Police Verification')),
                ],
                onChanged: (v) => setS(() => docType = v!),
                decoration: const InputDecoration(labelText: 'Document Type'),
              ),
              const SizedBox(height: 8),
              if (c.tenancies.isNotEmpty)
                DropdownButtonFormField<String?>(
                  initialValue: tenancyId,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('General PG Document')),
                    ...c.tenancies.map((t) => DropdownMenuItem(value: t.id, child: Text(t.tenantName, overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) => setS(() => tenancyId = v),
                  decoration: const InputDecoration(labelText: 'Resident (Optional)'),
                ),
              const SizedBox(height: 8),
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
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Add Caretaker or Tenant Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'caretaker', child: Text('Caretaker (Assigned PG Only)')),
                    DropdownMenuItem(value: 'tenant', child: Text('Tenant (Resident)')),
                  ],
                  onChanged: (v) => setS(() => role = v!),
                  decoration: const InputDecoration(labelText: 'Role'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: propId,
                  isExpanded: true,
                  items: c.properties
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => propId = v);
                  },
                  decoration: const InputDecoration(labelText: 'Assigned PG Property *'),
                ),
                const SizedBox(height: 8),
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
    );
  }

  void _openReassignPropertyDialog(BuildContext context, PgMember m) {
    final c = widget.ctrl;
    if (c.properties.isEmpty) return;
    String selectedProp = (m.assignedPropertyId != null && c.properties.any((p) => p.id == m.assignedPropertyId))
        ? m.assignedPropertyId!
        : c.properties.first.id;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Assign PG · ${m.fullName.isEmpty ? m.phone : m.fullName}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          content: DropdownButtonFormField<String>(
            initialValue: selectedProp,
            isExpanded: true,
            items: c.properties
                .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                .toList(),
            onChanged: (v) {
              if (v != null) setS(() => selectedProp = v);
            },
            decoration: const InputDecoration(labelText: 'Assigned PG Property'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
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
