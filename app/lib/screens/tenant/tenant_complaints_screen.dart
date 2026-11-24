import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class TenantComplaintsScreen extends StatelessWidget {
  final AppController ctrl;
  const TenantComplaintsScreen({super.key, required this.ctrl});

  void _openRaiseModal(BuildContext context) {
    final ten = ctrl.myTenancy;
    if (ten == null && ctrl.properties.isEmpty) return;
    final propId = ten?.propertyId ?? ctrl.properties.first.id;
    String category = 'Electrical';
    String priority = 'normal';
    final descCtrl = TextEditingController();
    Uint8List? photoBytes;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(ctrl.t('raise_complaint')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  items: const [
                    DropdownMenuItem(value: 'Electrical', child: Text('Electrical / AC')),
                    DropdownMenuItem(value: 'Plumbing', child: Text('Plumbing / Water')),
                    DropdownMenuItem(value: 'WiFi', child: Text('Wi-Fi / Network')),
                    DropdownMenuItem(value: 'Housekeeping', child: Text('Cleaning / Furniture')),
                  ],
                  onChanged: (v) => setS(() => category = v!),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  items: const [
                    DropdownMenuItem(value: 'normal', child: Text('Normal')),
                    DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                  ],
                  onChanged: (v) => setS(() => priority = v!),
                  decoration: const InputDecoration(labelText: 'Priority'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Describe the issue'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
                    if (x != null) {
                      final b = await x.readAsBytes();
                      setS(() => photoBytes = b);
                    }
                  },
                  icon: Icon(photoBytes != null ? Icons.check_circle : Icons.camera_alt_rounded),
                  label: Text(photoBytes != null ? ctrl.t('photo_attached') : 'Attach Photo'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (descCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await ctrl.raiseComplaint(
                  propertyId: propId,
                  roomId: ten?.roomId,
                  tenancyId: ten?.id,
                  category: category,
                  priority: priority,
                  description: descCtrl.text,
                  photoBytes: photoBytes,
                );
                if (context.mounted) showSnack(context, 'Ticket submitted!');
              },
              child: Text(ctrl.t('raise_complaint')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: ElevatedButton.icon(
            onPressed: () => _openRaiseModal(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
            label: Text(ctrl.t('raise_complaint')),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: ctrl.complaints.length,
            itemBuilder: (_, i) {
              final k = ctrl.complaints[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${k.category} · ${k.priority.toUpperCase()}',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            StatusPill(
                              text: k.status,
                              color: k.status == 'resolved' ? AppTheme.success : AppTheme.warning,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(k.description),
                        if (k.status == 'resolved') ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => ctrl.updateComplaintStatus(k.id, 'reopened'),
                              child: Text(ctrl.t('reopen_complaint'),
                                  style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ],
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
