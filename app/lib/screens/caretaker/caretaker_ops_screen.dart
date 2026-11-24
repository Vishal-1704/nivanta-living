import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class CaretakerOpsScreen extends StatelessWidget {
  final AppController ctrl;
  const CaretakerOpsScreen({super.key, required this.ctrl});

  void _openAddVisitorDialog(BuildContext context) {
    if (ctrl.properties.isEmpty) return;
    String propId = ctrl.assignedPropertyId ?? ctrl.properties.first.id;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctrl.t('visitor_register')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Visitor Name')),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Visitor Phone')),
            const SizedBox(height: 8),
            TextField(controller: purposeCtrl, decoration: const InputDecoration(labelText: 'Purpose / Room')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              await ctrl.addVisitor(
                propertyId: propId,
                name: nameCtrl.text,
                phone: phoneCtrl.text,
                purpose: purposeCtrl.text,
              );
            },
            child: Text(ctrl.t('save_changes')),
          ),
        ],
      ),
    );
  }

  void _openCheckoutSuggestDialog(BuildContext context, String tenancyId, String name) {
    final dedCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController();
    Uint8List? photoBytes;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Checkout Settlement · $name'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dedCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Suggested Deduction (₹)'),
              ),
              const SizedBox(height: 8),
              TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason (if any)')),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
                  if (x != null) {
                    final b = await x.readAsBytes();
                    setS(() => photoBytes = b);
                  }
                },
                icon: Icon(photoBytes != null ? Icons.check : Icons.camera_alt_rounded),
                label: Text(photoBytes != null ? ctrl.t('photo_attached') : 'Evidence Photo'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await ctrl.submitCheckoutRecommendation(
                  tenancyId: tenancyId,
                  deduction: double.tryParse(dedCtrl.text) ?? 0,
                  reason: reasonCtrl.text,
                  photoBytes: photoBytes,
                );
                if (context.mounted) showSnack(context, 'Sent for Owner approval');
              },
              child: const Text('Send to Owner'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddNoticeDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctrl.t('notices')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Notice Title')),
            const SizedBox(height: 8),
            TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Message')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              await ctrl.addNotice(title: titleCtrl.text, body: bodyCtrl.text);
            },
            child: const Text('Publish Notice'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: '${ctrl.t('tab_complaints')} (${ctrl.complaints.length})'),
              Tab(text: ctrl.t('visitor_register')),
              const Tab(text: 'Checkouts & Notices'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // 1. Complaints
                ListView.builder(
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
                                  Text('${k.category} (${k.priority.toUpperCase()})',
                                      style: const TextStyle(fontWeight: FontWeight.w800)),
                                  StatusPill(
                                    text: k.status,
                                    color: k.status == 'resolved' ? AppTheme.success : AppTheme.warning,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(k.description),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (k.photoUrl.isNotEmpty)
                                    TextButton(
                                      onPressed: () => showImagePreviewDialog(context, k.photoUrl, 'Complaint Photo'),
                                      child: const Text('View Photo'),
                                    ),
                                  const Spacer(),
                                  if (k.status != 'in_progress' && k.status != 'resolved')
                                    OutlinedButton(
                                      onPressed: () => ctrl.updateComplaintStatus(k.id, 'in_progress'),
                                      child: Text(ctrl.t('mark_in_progress')),
                                    ),
                                  const SizedBox(width: 8),
                                  if (k.status != 'resolved')
                                    FilledButton(
                                      onPressed: () => ctrl.updateComplaintStatus(k.id, 'resolved'),
                                      child: Text(ctrl.t('mark_resolved')),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // 2. Visitor Register
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: ElevatedButton.icon(
                        onPressed: () => _openAddVisitorDialog(context),
                        icon: const Icon(Icons.person_add_rounded),
                        label: const Text('+ Log Walk-in Visitor'),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: ctrl.visitors.length,
                        itemBuilder: (_, i) {
                          final v = ctrl.visitors[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                title: Text(v.visitorName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text('${v.visitorPhone} · ${v.purpose}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    StatusPill(text: v.status, color: ctrl.brand.primaryColor),
                                    if (v.status == 'expected')
                                      IconButton(
                                        icon: const Icon(Icons.login_rounded, color: AppTheme.success),
                                        onPressed: () => ctrl.updateVisitorStatus(v.id, 'checked_in'),
                                      ),
                                    if (v.status == 'checked_in')
                                      IconButton(
                                        icon: const Icon(Icons.logout_rounded, color: AppTheme.warning),
                                        onPressed: () => ctrl.updateVisitorStatus(v.id, 'checked_out'),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // 3. Checkouts & Notices
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _openAddNoticeDialog(context),
                      icon: const Icon(Icons.campaign_rounded),
                      label: const Text('+ Publish PG Notice'),
                    ),
                    const SizedBox(height: 14),
                    const Text('Active Tenants (Initiate Checkout)',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 8),
                    ...ctrl.tenancies.where((t) => t.status == 'active').map((ten) => Card(
                          child: ListTile(
                            title: Text(ten.tenantName),
                            subtitle: Text('${ctrl.roomLabel(ten.roomId)} · Deposit ${inrFormat.format(ten.securityDeposit)}'),
                            trailing: TextButton(
                              onPressed: () => _openCheckoutSuggestDialog(context, ten.id, ten.tenantName),
                              child: const Text('Checkout'),
                            ),
                          ),
                        )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
