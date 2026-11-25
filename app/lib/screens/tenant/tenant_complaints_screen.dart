import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/photo_helper.dart';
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Raise Maintenance Ticket', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  const Text('Category',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      ('Electrical', 'Electrical / AC'),
                      ('Plumbing', 'Plumbing / Water'),
                      ('WiFi', 'Wi-Fi / Network'),
                      ('Housekeeping', 'Cleaning / Furniture'),
                    ].map((item) {
                      return ChoiceChip(
                        label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                        selected: category == item.$1,
                        onSelected: (_) => setS(() => category = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Priority',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      ('normal', 'Normal (48h SLA)'),
                      ('urgent', 'Urgent (24h SLA)'),
                    ].map((item) {
                      return ChoiceChip(
                        label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                        selected: priority == item.$1,
                        onSelected: (_) => setS(() => priority = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Describe the issue'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Attach Issue Photo');
                      if (b != null) setS(() => photoBytes = b);
                    },
                    icon: Icon(photoBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                    label: Text(photoBytes != null ? 'Photo Attached ✓' : 'Take / Attach Photo'),
                  ),
                  const SizedBox(height: 14),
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
                    child: const Text('Submit Ticket'),
                  ),
                ],
              ),
            ),
          ),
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
            label: const Text('Raise Maintenance Ticket'),
          ),
        ),
        Expanded(
          child: ctrl.complaints.isEmpty
              ? const Center(
                  child: Text('No complaints raised yet.', style: TextStyle(color: AppTheme.textSecondary)),
                )
              : ListView.builder(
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
                                  Expanded(
                                    child: Text(
                                      '${k.category} · ${k.priority.toUpperCase()}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                    ),
                                  ),
                                  StatusPill(
                                    text: k.status,
                                    color: k.status == 'resolved' ? AppTheme.success : AppTheme.warning,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(k.description, style: const TextStyle(fontSize: 13)),
                              const SizedBox(height: 6),
                              Text(
                                'Logged ${DateFormat('dd MMM, hh:mm a').format(k.createdAt)}',
                                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                              ),
                              if (k.status == 'resolved') ...[
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => ctrl.updateComplaintStatus(k.id, 'reopened'),
                                    child: const Text(
                                      'Reopen Issue',
                                      style: TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w600),
                                    ),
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
