import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class TenantMoreScreen extends StatelessWidget {
  final AppController ctrl;
  const TenantMoreScreen({super.key, required this.ctrl});

  void _openPreNotifyVisitorSheet(BuildContext context) {
    final ten = ctrl.myTenancy;
    if (ten == null && ctrl.properties.isEmpty) return;
    final propId = ten?.propertyId ?? ctrl.properties.first.id;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();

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
            Text(ctrl.t('pre_notify_visitor'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Visitor Name')),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Visitor Phone')),
            const SizedBox(height: 8),
            TextField(controller: purposeCtrl, decoration: const InputDecoration(labelText: 'Visit Time / Purpose')),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await ctrl.addVisitor(
                  propertyId: propId,
                  roomId: ten?.roomId,
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  purpose: purposeCtrl.text,
                );
                if (context.mounted) showSnack(context, 'Caretaker notified!');
              },
              child: Text('${ctrl.t('pre_notify_visitor')} →'),
            ),
          ],
        ),
      ),
    );
  }

  void _openLeaveRequestSheet(BuildContext context) {
    final ten = ctrl.myTenancy;
    if (ten == null) return;
    final daysCtrl = TextEditingController(text: '5');
    final reasonCtrl = TextEditingController(text: 'Going hometown / vacation');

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
            Text(ctrl.t('leave_request'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            TextField(
              controller: daysCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Number of Days Away'),
            ),
            const SizedBox(height: 8),
            TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason / Destination')),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final d = int.tryParse(daysCtrl.text) ?? 3;
                Navigator.pop(ctx);
                await ctrl.submitLeaveRequest(
                  tenancy: ten,
                  fromDate: DateTime.now(),
                  toDate: DateTime.now().add(Duration(days: d)),
                  reason: reasonCtrl.text,
                );
                if (context.mounted) showSnack(context, 'Leave notice shared with PG Caretaker & Owner!');
              },
              child: Text('${ctrl.t('leave_request')} →'),
            ),
          ],
        ),
      ),
    );
  }

  void _openUploadKycSheet(BuildContext context) {
    final ten = ctrl.myTenancy;
    final titleCtrl = TextEditingController(text: 'Resident ID / KYC Proof');
    Uint8List? bytes;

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
              Text(ctrl.t('upload_document'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Document Title')),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final b = await pickAndCompressPhoto(ctx, title: 'ID / Agreement Document');
                  if (b != null) setS(() => bytes = b);
                },
                icon: Icon(bytes != null ? Icons.check_circle : Icons.badge_rounded),
                label: Text(
                  bytes != null
                      ? '${ctrl.t('photo_attached')} (${(bytes!.length / 1024).toStringAsFixed(0)} KB)'
                      : 'Select / Capture ID or Agreement',
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  if (bytes == null) return;
                  Navigator.pop(ctx);
                  await ctrl.uploadDocument(
                    title: titleCtrl.text,
                    docType: 'kyc_meta',
                    fileBytes: bytes!,
                    propertyId: ten?.propertyId,
                    tenancyId: ten?.id,
                  );
                  if (context.mounted) showSnack(context, 'KYC Document uploaded!');
                },
                child: Text('${ctrl.t('upload_document')} →'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openChangePasswordSheet(BuildContext context) {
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
            Text(ctrl.t('change_password'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            TextField(controller: passCtrl, obscureText: true, decoration: InputDecoration(labelText: ctrl.t('password'))),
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

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person_pin_rounded),
                title: Text(ctrl.t('pre_notify_visitor'), style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openPreNotifyVisitorSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.luggage_rounded),
                title: Text(ctrl.t('leave_request'), style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openLeaveRequestSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.upload_file_rounded),
                title: Text(ctrl.t('upload_document'), style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openUploadKycSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.lock_reset_rounded),
                title: Text(ctrl.t('change_password'), style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openChangePasswordSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(ctrl.t('update_email'), style: const TextStyle(fontWeight: FontWeight.w600)),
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
                            if (context.mounted) showSnack(context, 'Email updated!');
                          },
                          child: Text(ctrl.t('save_changes')),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: AppTheme.danger),
                title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.danger)),
                onTap: () => ctrl.signOut(),
              ),
            ],
          ),
        ),
        if (ctrl.leaveRequests.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(ctrl.t('leave_request'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...ctrl.leaveRequests.map((lv) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      '${DateFormat('dd MMM').format(lv.fromDate)} → ${DateFormat('dd MMM').format(lv.toDate)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(lv.reason),
                    trailing: StatusPill(text: lv.status, color: AppTheme.info),
                  ),
                ),
              )),
        ],
        const SizedBox(height: 16),
        Text(ctrl.t('document_centre'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (ctrl.documents.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('PG agreements, house rules & KYC documents appear here.'),
            ),
          ),
        ...ctrl.documents.map((d) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.description_rounded),
                  title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(d.docType.toUpperCase()),
                  trailing: d.fileUrl.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.visibility_rounded),
                          onPressed: () => showImagePreviewDialog(context, d.fileUrl, d.title),
                        )
                      : null,
                ),
              ),
            )),
      ],
    );
  }
}
