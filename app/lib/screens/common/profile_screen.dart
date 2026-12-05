import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/photo_helper.dart';
import '../../core/qr_decoder.dart';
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
              // 1. Payments & Daily Operations Setup (Most-used Owner settings at top)
              _buildSectionHeader('PAYMENTS & OPERATIONS'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.surfaceBorder),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.qr_code_2_rounded, color: primary),
                      title: const Text('Owner UPI ID & Payment QR',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: Text(
                        'UPI: ${c.org?.ownerUpiId.isNotEmpty == true ? c.org!.ownerUpiId : "Not set"} · QR ${c.org?.ownerUpiQrUrl.isNotEmpty == true ? "Uploaded ✓" : "Missing"}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                      onTap: () => _openOwnerUpiSheet(context),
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
                    if (c.whatsappStatus?['configured'] == true) ...[
                      const Divider(height: 1, color: AppTheme.surfaceBorder),
                      Builder(builder: (context) {
                        final wa = c.whatsappStatus!;
                        final active = wa['is_active'] == true;
                        final mode = (wa['template_mode'] ?? 'sandbox').toString();
                        final phone = (wa['display_phone'] ?? '').toString();
                        return ListTile(
                          leading: Icon(Icons.notifications_active_outlined, color: active ? AppTheme.success : AppTheme.textMuted),
                          title: const Text('WhatsApp Alerts',
                              style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                          subtitle: Text(
                            active
                                ? '${mode == 'sandbox' ? 'Sandbox Demo' : 'Automated'} Active${phone.isNotEmpty ? ' · $phone' : ''}'
                                : 'Paused by Nivanta Support',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                          trailing: active
                              ? TextButton(
                                  onPressed: c.busy
                                      ? null
                                      : () async {
                                          try {
                                            await c.sendOwnerDailySnapshotNow();
                                            if (context.mounted) {
                                              showSnack(context, '8 PM summary sent to your WhatsApp!');
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                                            }
                                          }
                                        },
                                  child: const Text('Send Summary', style: TextStyle(fontSize: 12)),
                                )
                              : const StatusPill(text: 'Paused', color: AppTheme.textMuted),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2. Properties & Rooms Setup (Compact rows + quick actions)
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
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                              child: Row(
                                children: [
                                  Icon(Icons.apartment_rounded, color: primary, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.city.isNotEmpty ? '${p.name} · ${p.city}' : p.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '$roomCount rooms · $bedCount beds · ₹${p.electricityRate.toStringAsFixed(0)}/kWh',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () => showEditPropertySettingsSheet(context, c, p),
                                    child: const Text('Rules', style: TextStyle(fontSize: 12)),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () => showAddRoomSheet(context, c, initialPropertyId: p.id),
                                    child: const Text('+ Room', style: TextStyle(fontSize: 12)),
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

              // 3. Team & Access (Caretakers inline; Resident logins neatly in a searchable sheet)
              _buildSectionHeader('TEAM & ACCESS LOGINS'),
              Builder(builder: (context) {
                final caretakers = c.members.where((m) => m.role == 'caretaker').toList();
                final residentLogins = c.members.where((m) => m.role == 'tenant').toList();
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.person_add_alt_1_rounded, color: primary),
                        title: const Text('Add Staff or Resident Login', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        subtitle: Text(
                          '${caretakers.length} Caretakers · ${residentLogins.length} Residents',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                        trailing: TextButton.icon(
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add'),
                          onPressed: () => _openInviteMemberSheet(context),
                        ),
                      ),
                      if (caretakers.isNotEmpty) ...[
                        for (final m in caretakers)
                          Builder(builder: (context) {
                            final effProp = c.propertyById(m.assignedPropertyId);
                            final assignedPg = effProp != null
                                ? (effProp.city.isNotEmpty ? '${effProp.name} · ${effProp.city}' : effProp.name)
                                : null;
                            return Column(
                              children: [
                                const Divider(height: 1, color: AppTheme.surfaceBorder),
                                ListTile(
                                  title: Text(
                                    '${m.fullName.isEmpty ? m.phone : m.fullName} · Caretaker',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Phone: ${m.phone}', style: const TextStyle(fontSize: 12)),
                                      const SizedBox(height: 4),
                                      StatusPill(
                                        text: assignedPg != null ? 'PG: $assignedPg' : 'No PG Assigned',
                                        color: assignedPg != null ? primary : AppTheme.warning,
                                      ),
                                    ],
                                  ),
                                  trailing: Wrap(
                                    spacing: 2,
                                    children: [
                                      if (c.properties.isNotEmpty)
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
                      if (residentLogins.isNotEmpty) ...[
                        const Divider(height: 1, color: AppTheme.surfaceBorder),
                        ListTile(
                          leading: Icon(Icons.people_outline_rounded, color: primary),
                          title: const Text('Resident App Logins',
                              style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                          subtitle: Text(
                            '${residentLogins.length} accounts · Search or reset resident PINs',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                          onTap: () => _openResidentLoginsSheet(context),
                        ),
                      ],
                    ],
                  ),
                );
              }),
              const SizedBox(height: 18),

              _buildSectionHeader('ACCOUNT & SECURITY'),
            ],

            // Account Security & Session card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.surfaceBorder),
              ),
              child: Column(
                children: [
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
                '${c.brand.appName}\nPowered by Nivanta Living',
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

  void _openResidentLoginsSheet(BuildContext context) {
    final c = widget.ctrl;
    final primary = c.brand.primaryColor;
    String? propertyFilter;
    String? locationFilter;
    String search = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final cities = c.properties.map((p) => p.city.trim()).where((s) => s.isNotEmpty).toSet().toList();
          final residents = c.members.where((m) {
            if (m.role != 'tenant') return false;
            final activeTen = c.tenancies.where((t) => t.tenantUserId == m.userId && t.status != 'checked_out').firstOrNull;
            final effPropId = m.assignedPropertyId ?? activeTen?.propertyId;
            final effProp = c.propertyById(effPropId);
            if (propertyFilter != null && effPropId != propertyFilter) return false;
            if (locationFilter != null &&
                (effProp?.city.trim().toLowerCase() ?? '') != locationFilter!.toLowerCase()) {
              return false;
            }
            final mq = search.trim().toLowerCase();
            if (mq.isNotEmpty) {
              final hay = '${m.fullName} ${m.phone} ${effProp?.name ?? ''} ${effProp?.city ?? ''} ${effPropId ?? ''}'
                  .toLowerCase();
              if (!hay.contains(mq)) return false;
            }
            return true;
          }).toList();

          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 18, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Resident App Logins (${residents.length})',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                      ],
                    ),
                    TextField(
                      onChanged: (v) => setS(() => search = v),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                        hintText: 'Search by name, phone, PG or city...',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                    if (cities.length > 1 || c.properties.length > 1) ...[
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (cities.length > 1)
                              ...cities.map((city) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: FilterChip(
                                      label: Text(city, style: const TextStyle(fontSize: 11.5)),
                                      selected: locationFilter == city,
                                      onSelected: (sel) => setS(() {
                                        locationFilter = sel ? city : null;
                                        if (sel && propertyFilter != null) {
                                          final pCity = c.propertyCity(propertyFilter).trim().toLowerCase();
                                          if (pCity != city.toLowerCase()) propertyFilter = null;
                                        }
                                      }),
                                    ),
                                  )),
                            if (c.properties.length > 1)
                              ...c.properties.map((p) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: FilterChip(
                                      label: Text(p.name, style: const TextStyle(fontSize: 11.5)),
                                      selected: propertyFilter == p.id,
                                      onSelected: (sel) => setS(() => propertyFilter = sel ? p.id : null),
                                    ),
                                  )),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Flexible(
                      child: residents.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: Text('No resident logins match this filter.',
                                    style: TextStyle(color: AppTheme.textSecondary)),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: residents.length,
                              separatorBuilder: (_, _) => const Divider(height: 1, color: AppTheme.surfaceBorder),
                              itemBuilder: (_, i) {
                                final m = residents[i];
                                final activeTen = c.tenancies
                                    .where((t) => t.tenantUserId == m.userId && t.status != 'checked_out')
                                    .firstOrNull;
                                final effProp = c.propertyById(m.assignedPropertyId ?? activeTen?.propertyId);
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    m.fullName.isEmpty ? m.phone : m.fullName,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                  ),
                                  subtitle: Text(
                                    '${m.phone}${activeTen != null ? ' · ${c.bedLabelById(activeTen.bedId)}' : ''}${effProp != null ? ' · ${effProp.name}' : ''}',
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                  ),
                                  trailing: TextButton(
                                    style: TextButton.styleFrom(foregroundColor: primary),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _openResetMemberPassDialog(context, m.userId, m.fullName);
                                    },
                                    child: const Text('Reset PIN', style: TextStyle(fontSize: 12)),
                                  ),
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

  void _openOwnerUpiSheet(BuildContext context) {
    final c = widget.ctrl;
    final upiCtrl = TextEditingController(text: c.org?.ownerUpiId ?? '');
    Uint8List? qrBytes;
    DecodedQrResult? decodedQr;
    bool qrAttempted = false;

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
                  const Text('Owner UPI ID & Payment QR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text(
                    'Residents pay directly to this UPI ID / QR with zero payment gateway fees.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  if (qrBytes == null && (c.org?.ownerUpiQrUrl.isNotEmpty ?? false)) ...[
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(c.org!.ownerUpiQrUrl, width: 56, height: 56, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextButton.icon(
                            onPressed: () => showImagePreviewDialog(ctx, c.org!.ownerUpiQrUrl, 'Current Owner UPI QR'),
                            icon: const Icon(Icons.zoom_in_rounded, size: 18),
                            label: const Text('Preview Uploaded QR'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Upload Owner UPI QR Image', highResForQr: true);
                      if (b == null) return;
                      final parsed = decodeQrFromBytes(b);
                      setS(() {
                        qrBytes = b;
                        decodedQr = parsed;
                        qrAttempted = true;
                        if (parsed != null && parsed.isUpi && upiCtrl.text.trim().isEmpty) {
                          upiCtrl.text = parsed.upiId!;
                        }
                      });
                    },
                    icon: Icon(qrBytes != null ? Icons.check_circle : Icons.qr_code_scanner_rounded),
                    label: Text(qrBytes != null ? 'Replace Selected UPI QR' : 'Upload / Replace UPI QR Image'),
                  ),
                  if (qrAttempted) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (decodedQr?.isUpi == true) ? AppTheme.successBg : AppTheme.warningBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (decodedQr?.isUpi == true) ? AppTheme.successBorder : AppTheme.warningBorder,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            decodedQr == null
                                ? 'Could not auto-read QR pattern from this photo.'
                                : (decodedQr!.isUpi ? 'QR Parsed & Verified ✓' : 'QR Decoded (Non-UPI format)'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: (decodedQr?.isUpi == true) ? AppTheme.success : AppTheme.warning,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (decodedQr?.isUpi == true) ...[
                            Text('UPI ID (pa): ${decodedQr!.upiId}',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            if ((decodedQr!.payeeName ?? '').isNotEmpty)
                              Text('Payee Name (pn): ${decodedQr!.payeeName}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                            const SizedBox(height: 2),
                            Text('QR URI: ${decodedQr!.rawText}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                            if (upiCtrl.text.trim() != decodedQr!.upiId) ...[
                              const SizedBox(height: 6),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: () => setS(() => upiCtrl.text = decodedQr!.upiId!),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: Text('Use "${decodedQr!.upiId}" in UPI ID field'),
                              ),
                            ],
                          ] else if (decodedQr != null) ...[
                            Text('Decoded data: ${decodedQr!.rawText}',
                                style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
                          ] else ...[
                            const Text(
                              'Please verify your Owner UPI ID manually below or upload a clearer QR screenshot.',
                              style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: upiCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Owner UPI ID (VPA)',
                      hintText: 'e.g. rameshpg@okicici',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      try {
                        await c.updateOwnerUpi(upiId: upiCtrl.text, upiQrBytes: qrBytes);
                        if (context.mounted) showSnack(context, 'Owner UPI & QR updated!');
                      } catch (e) {
                        if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                      }
                    },
                    child: const Text('Save UPI & QR'),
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

  void _showChangePasswordDialog(BuildContext context) => showChangePasswordSheet(context, widget.ctrl);

  void _showRecoveryEmailDialog(BuildContext context) {
    final emCtrl = TextEditingController(text: widget.ctrl.userRecoveryEmail);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Recovery Email', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text(
                  'Used for password-reset links. Your 10-digit Mobile + PIN login continues to work anytime.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      final sent = await widget.ctrl.updateRecoveryEmail(emCtrl.text);
                      if (context.mounted) {
                        showSnack(
                          context,
                          sent
                              ? 'Recovery email saved! Confirmation link sent to your inbox.'
                              : 'Recovery email saved!',
                        );
                      }
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                    }
                  },
                  child: const Text('Save Recovery Email'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
