import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_controller.dart';
import '../../core/brand_config.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerFinanceScreen extends StatelessWidget {
  final AppController ctrl;
  const OwnerFinanceScreen({super.key, required this.ctrl});

  void _openAddStaffExpenseSheet(BuildContext context) {
    if (ctrl.properties.isEmpty) return;
    String propId = ctrl.properties.first.id;
    String category = 'caretaker_salary';
    String mode = 'upi';
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    Uint8List? receiptBytes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ctrl.t('add_staff_expense'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: propId,
                  items: ctrl.properties.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
                  onChanged: (v) => setS(() => propId = v!),
                  decoration: const InputDecoration(labelText: 'Property'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  items: const [
                    DropdownMenuItem(value: 'caretaker_salary', child: Text('Caretaker Salary')),
                    DropdownMenuItem(value: 'cook_salary', child: Text('Cook / Housekeeping Salary')),
                    DropdownMenuItem(value: 'building_lease', child: Text('Building Lease / EMI')),
                    DropdownMenuItem(value: 'electricity_main', child: Text('Main Discom Electricity Bill')),
                    DropdownMenuItem(value: 'wifi_internet', child: Text('Wi-Fi / Broadband')),
                    DropdownMenuItem(value: 'maintenance', child: Text('Major Maintenance / Capex')),
                  ],
                  onChanged: (v) => setS(() => category = v!),
                  decoration: const InputDecoration(labelText: 'Expense Category'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Staff / Vendor Name'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amtCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Amount (₹)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: mode,
                        items: const [
                          DropdownMenuItem(value: 'upi', child: Text('UPI')),
                          DropdownMenuItem(value: 'bank', child: Text('Bank Transfer')),
                          DropdownMenuItem(value: 'cash', child: Text('Cash')),
                        ],
                        onChanged: (v) => setS(() => mode = v!),
                        decoration: const InputDecoration(labelText: 'Mode'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes')),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
                    if (x != null) {
                      final b = await x.readAsBytes();
                      setS(() => receiptBytes = b);
                    }
                  },
                  icon: Icon(receiptBytes != null ? Icons.check_circle : Icons.receipt_long_rounded),
                  label: Text(receiptBytes != null ? ctrl.t('photo_attached') : 'Attach Invoice / Receipt'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final amt = double.tryParse(amtCtrl.text);
                    if (amt == null || amt <= 0) return;
                    Navigator.pop(ctx);
                    await ctrl.addStaffExpense(
                      propertyId: propId,
                      category: category,
                      staffOrVendorName: nameCtrl.text.isEmpty ? category : nameCtrl.text,
                      amount: amt,
                      paymentMode: mode,
                      notes: notesCtrl.text,
                      receiptBytes: receiptBytes,
                    );
                    if (context.mounted) showSnack(context, 'Expense recorded in P&L!');
                  },
                  child: Text('${ctrl.t('save_changes')} →'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openBrandingAndQrSheet(BuildContext context) {
    final nameCtrl = TextEditingController(text: ctrl.org?.name ?? ctrl.brand.appName);
    final upiCtrl = TextEditingController(text: ctrl.org?.ownerUpiId ?? '');
    String hex = BrandConfig.toHex(ctrl.brand.primaryColor);
    final noticeCtrl = TextEditingController(text: (ctrl.org?.defaultNoticeDays ?? 30).toString());
    Uint8List? qrBytes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ctrl.t('white_label_branding'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: ctrl.t('pg_brand_name'))),
                const SizedBox(height: 8),
                TextField(controller: upiCtrl, decoration: InputDecoration(labelText: ctrl.t('owner_upi_id'))),
                const SizedBox(height: 12),
                const Text('White-Label Accent Preset:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppTheme.whiteLabelPresets.map((p) {
                    final pHex = p['hex'] as String;
                    final pCol = p['color'] as Color;
                    final selected = hex.toUpperCase() == pHex.toUpperCase();
                    return ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: pCol, radius: 8),
                      label: Text(p['name'] as String),
                      selected: selected,
                      onSelected: (_) => setS(() => hex = pHex),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noticeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Default Notice Period (Days)'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
                    if (x != null) {
                      final b = await x.readAsBytes();
                      setS(() => qrBytes = b);
                    }
                  },
                  icon: Icon(qrBytes != null ? Icons.check_circle : Icons.qr_code_2_rounded),
                  label: Text(qrBytes != null ? 'UPI QR Selected ✓' : ctrl.t('upload_upi_qr')),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await ctrl.updateOrgBranding(
                      name: nameCtrl.text,
                      upiId: upiCtrl.text,
                      primaryHex: hex,
                      noticeDays: int.tryParse(noticeCtrl.text) ?? 30,
                      upiQrBytes: qrBytes,
                    );
                    if (context.mounted) showSnack(context, 'Brand & UPI settings saved!');
                  },
                  child: Text('${ctrl.t('save_changes')} →'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openUploadDocumentSheet(BuildContext context) {
    final titleCtrl = TextEditingController();
    String docType = 'agreement';
    String? tenancyId;
    Uint8List? fileBytes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ctrl.t('upload_document'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Document Title')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: docType,
                items: const [
                  DropdownMenuItem(value: 'agreement', child: Text('Digital Rent Agreement')),
                  DropdownMenuItem(value: 'house_rules', child: Text('PG House Rules & Visitor Policy')),
                  DropdownMenuItem(value: 'kyc_meta', child: Text('Tenant ID / Police Verification')),
                  DropdownMenuItem(value: 'deposit_receipt', child: Text('Security Deposit Receipt')),
                ],
                onChanged: (v) => setS(() => docType = v!),
                decoration: const InputDecoration(labelText: 'Document Type'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: tenancyId,
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Residents (PG-Wide Document)')),
                  ...ctrl.tenancies.map((t) => DropdownMenuItem(value: t.id, child: Text(t.tenantName))),
                ],
                onChanged: (v) => setS(() => tenancyId = v),
                decoration: const InputDecoration(labelText: 'Visibility'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
                  if (x != null) {
                    final b = await x.readAsBytes();
                    setS(() => fileBytes = b);
                  }
                },
                icon: Icon(fileBytes != null ? Icons.check_circle : Icons.upload_file_rounded),
                label: Text(fileBytes != null ? ctrl.t('photo_attached') : 'Select Image / Scan'),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty || fileBytes == null) return;
                  Navigator.pop(ctx);
                  await ctrl.uploadDocument(
                    title: titleCtrl.text,
                    docType: docType,
                    fileBytes: fileBytes!,
                    tenancyId: tenancyId,
                  );
                  if (context.mounted) showSnack(context, 'Document published to PG Document Centre!');
                },
                child: Text('${ctrl.t('upload_document')} →'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPublicPgWebsitePreview(BuildContext context) {
    final vacantBeds = ctrl.beds.where((b) => b.status == 'vacant').length;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.stoneCanvas,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppTheme.obsidianMetalCard(ctrl.brand.primaryColor),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusPill(text: 'LIVE WHITE-LABEL PG STOREFRONT', color: ctrl.brand.primaryColor),
                  const SizedBox(height: 10),
                  Text(
                    ctrl.brand.appName,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ctrl.properties.map((p) => p.city).toSet().join(" · ")} · $vacantBeds Beds Available Now',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...ctrl.properties.map((p) {
              final pRooms = ctrl.rooms.where((r) => r.propertyId == p.id).toList();
              final pVac = ctrl.beds.where((b) => b.propertyId == p.id && b.status == 'vacant').length;
              final minRent = pRooms.isEmpty
                  ? 8000.0
                  : pRooms.map((r) => r.defaultRent).reduce((a, b) => a < b ? a : b);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                    subtitle: Text('${p.address} · From ${inrFormat.format(minRent)}/mo + Sub-Meter @ ₹${p.electricityRate.toStringAsFixed(0)}/kWh'),
                    trailing: StatusPill(text: '$pVac Vacant', color: AppTheme.info),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                ctrl.shareOnWhatsApp(
                  phone: '',
                  message:
                      'Check out ${ctrl.brand.appName} (${ctrl.properties.length} properties, $vacantBeds beds currently open). Transparent sub-meter billing & direct UPI rent.',
                );
              },
              icon: const Icon(Icons.share_rounded),
              label: const Text('Share Branded PG Storefront on WhatsApp →'),
            ),
          ],
        ),
      ),
    );
  }

  void _openInviteOrResetSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String role = 'caretaker';
    String? propId = ctrl.properties.isNotEmpty ? ctrl.properties.first.id : null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ctrl.t('invite_member'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  items: const [
                    DropdownMenuItem(value: 'caretaker', child: Text('Caretaker')),
                    DropdownMenuItem(value: 'tenant', child: Text('Tenant')),
                  ],
                  onChanged: (v) => setS(() => role = v!),
                  decoration: const InputDecoration(labelText: 'Role'),
                ),
                const SizedBox(height: 8),
                if (ctrl.properties.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: propId,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All Properties')),
                      ...ctrl.properties.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))),
                    ],
                    onChanged: (v) => setS(() => propId = v),
                    decoration: const InputDecoration(labelText: 'Assigned Property'),
                  ),
                const SizedBox(height: 8),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: ctrl.t('full_name'))),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: ctrl.t('phone_10')),
                ),
                const SizedBox(height: 8),
                TextField(controller: emailCtrl, decoration: InputDecoration(labelText: ctrl.t('email_optional'))),
                const SizedBox(height: 8),
                TextField(controller: passCtrl, decoration: InputDecoration(labelText: ctrl.t('password'))),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await ctrl.manageTeamMember(
                        action: 'create',
                        memberRole: role,
                        fullName: nameCtrl.text,
                        phone: phoneCtrl.text,
                        email: emailCtrl.text,
                        password: passCtrl.text,
                        assignedPropertyId: propId,
                      );
                      if (context.mounted) showSnack(context, 'Account created!');
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString(), isError: true);
                    }
                  },
                  child: const Text('Create Login Account →'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openChangeOwnPasswordSheet(BuildContext context) {
    final passCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ctrl.t('change_password'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: ctrl.t('password')),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                if (passCtrl.text.trim().length < 6) return;
                Navigator.pop(ctx);
                await ctrl.changeOwnPassword(passCtrl.text.trim());
                if (context.mounted) showSnack(context, 'Password updated!');
              },
              child: Text(ctrl.t('save_changes')),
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
        title: Text('Reset PIN/Password · $name'),
        content: TextField(controller: passCtrl, decoration: InputDecoration(labelText: ctrl.t('password'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctrl.t('cancel'))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ctrl.manageTeamMember(
                  action: 'reset_password',
                  targetUserId: userId,
                  password: passCtrl.text,
                );
                if (context.mounted) showSnack(context, 'Password updated for $name');
              } catch (e) {
                if (context.mounted) showSnack(context, e.toString(), isError: true);
              }
            },
            child: Text(ctrl.t('save_changes')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final income = ctrl.totalCollectedThisMonth;
    final exp = ctrl.totalExpenses;
    final net = income - exp;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Daylight P&L Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: AppTheme.obsidianMetalCard(ctrl.brand.primaryColor),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MONTHLY OPERATING P&L LEDGER',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.6),
              ),
              const SizedBox(height: 6),
              Text(
                inrFormat.format(net),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Inflow: ${inrFormat.format(income)}',
                      style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.w600, fontSize: 12)),
                  Text('Expenses: ${inrFormat.format(exp)}',
                      style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w600, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: ctrl.brand.primaryColor, foregroundColor: Colors.white),
                  onPressed: () => _openAddStaffExpenseSheet(context),
                  icon: const Icon(Icons.add_card_rounded, size: 17),
                  label: Text(ctrl.t('add_staff_expense')),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Enterprise Configuration & White-Label Studio
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.palette_rounded),
                title: Text(ctrl.t('white_label_branding'), style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('UPI: ${ctrl.org?.ownerUpiId.isNotEmpty == true ? ctrl.org!.ownerUpiId : "Not set"} · QR ${ctrl.org?.ownerUpiQrUrl.isNotEmpty == true ? "Uploaded ✓" : "Missing"}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openBrandingAndQrSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.public_rounded),
                title: Text(ctrl.t('public_pg_page'), style: const TextStyle(fontWeight: FontWeight.w800)),
                trailing: const Icon(Icons.north_east_rounded, size: 18),
                onTap: () => _openPublicPgWebsitePreview(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.upload_file_rounded),
                title: Text(ctrl.t('upload_document'), style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${ctrl.documents.length} documents in PG Document Centre'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openUploadDocumentSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.person_add_alt_1_rounded),
                title: Text(ctrl.t('invite_member'), style: const TextStyle(fontWeight: FontWeight.w800)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openInviteOrResetSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.lock_reset_rounded),
                title: Text(ctrl.t('change_password'), style: const TextStyle(fontWeight: FontWeight.w800)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openChangeOwnPasswordSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(ctrl.t('update_email'), style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(ctrl.userRecoveryEmail.isEmpty ? 'Not set' : ctrl.userRecoveryEmail),
                onTap: () {
                  final emCtrl = TextEditingController(text: ctrl.userRecoveryEmail);
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(ctrl.t('update_email')),
                      content: TextField(controller: emCtrl, keyboardType: TextInputType.emailAddress),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctrl.t('cancel'))),
                        ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await ctrl.updateRecoveryEmail(emCtrl.text);
                            if (context.mounted) showSnack(context, 'Recovery email saved!');
                          },
                          child: Text(ctrl.t('save_changes')),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        if (ctrl.staffExpenses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(ctrl.t('staff_payroll'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 8),
          ...ctrl.staffExpenses.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text('${e.staffOrVendorName} · ${inrFormat.format(e.amount)}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${ctrl.propertyName(e.propertyId)} · ${e.category} (${e.paymentMode.toUpperCase()})'),
                    trailing: e.receiptUrl.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.receipt_long_rounded),
                            onPressed: () => showImagePreviewDialog(context, e.receiptUrl, e.staffOrVendorName),
                          )
                        : null,
                  ),
                ),
              )),
        ],

        const SizedBox(height: 16),
        const Text('Team & Resident Accounts', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        const SizedBox(height: 8),
        ...ctrl.members.map((m) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text('${m.fullName.isEmpty ? m.phone : m.fullName} (${m.role.toUpperCase()})',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Phone: ${m.phone}${m.recoveryEmail.isNotEmpty ? ' · ${m.recoveryEmail}' : ''}'),
                  trailing: TextButton(
                    onPressed: () => _openResetMemberPassDialog(context, m.userId, m.fullName),
                    child: const Text('Reset PIN'),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}
