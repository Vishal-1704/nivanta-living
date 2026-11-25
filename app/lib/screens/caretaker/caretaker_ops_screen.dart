import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class CaretakerOpsScreen extends StatefulWidget {
  final AppController ctrl;
  const CaretakerOpsScreen({super.key, required this.ctrl});

  @override
  State<CaretakerOpsScreen> createState() => _CaretakerOpsScreenState();
}

class _CaretakerOpsScreenState extends State<CaretakerOpsScreen> {
  String _issueFilter = 'open'; // 'open', 'resolved', 'all'
  String _visitorFilter = 'active'; // 'active', 'checked_out', 'all'
  String _checkoutQuery = '';

  Future<void> _runWithFeedback(BuildContext context, Future<void> Function() op, {String? okMsg}) async {
    try {
      await op();
      if (okMsg != null && context.mounted) showSnack(context, okMsg);
    } on OfflineQueuedException catch (e) {
      if (context.mounted) showSnack(context, e.message);
    } catch (e) {
      if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  void _openAddVisitorSheet(BuildContext context) {
    final ctrl = widget.ctrl;
    if (ctrl.properties.isEmpty) return;
    final propId = ctrl.activeCarePropertyId ?? ctrl.properties.first.id;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ctrl.t('visitor_register'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Visitor Name')),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Visitor Mobile'),
                ),
                const SizedBox(height: 10),
                TextField(controller: purposeCtrl, decoration: const InputDecoration(labelText: 'Room # / Purpose')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    await _runWithFeedback(
                      context,
                      () => ctrl.addVisitor(
                        propertyId: propId,
                        name: nameCtrl.text,
                        phone: phoneCtrl.text,
                        purpose: purposeCtrl.text,
                      ),
                      okMsg: 'Visitor logged!',
                    );
                  },
                  child: const Text('Save Visitor Entry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAddLeadSheet(BuildContext context) {
    final ctrl = widget.ctrl;
    if (ctrl.properties.isEmpty) return;
    final propId = ctrl.activeCarePropertyId ?? ctrl.properties.first.id;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final tokenCtrl = TextEditingController(text: '0');
    final notesCtrl = TextEditingController();
    String stage = 'visit_scheduled';
    String? heldBedId;
    final vacantBeds = ctrl.beds.where((b) => b.propertyId == propId && b.status == 'vacant').toList();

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
                  const Text('Log Walk-In Enquiry / Bed Hold', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Visitor / Prospect Name')),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: '10-Digit Mobile Number'),
                  ),
                  const SizedBox(height: 10),
                  const Text('Enquiry Stage',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Enquiry', style: TextStyle(fontSize: 12)),
                        selected: stage == 'enquiry',
                        onSelected: (_) => setS(() => stage = 'enquiry'),
                      ),
                      ChoiceChip(
                        label: const Text('Visit Scheduled', style: TextStyle(fontSize: 12)),
                        selected: stage == 'visit_scheduled',
                        onSelected: (_) => setS(() => stage = 'visit_scheduled'),
                      ),
                      ChoiceChip(
                        label: const Text('Token Hold', style: TextStyle(fontSize: 12)),
                        selected: stage == 'token_hold',
                        onSelected: (_) => setS(() => stage = 'token_hold'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (vacantBeds.isNotEmpty)
                    SheetPickerField(
                      label: 'Hold Vacant Bed (Optional)',
                      valueText: heldBedId == null ? 'No Bed Held Yet' : ctrl.bedLabelById(heldBedId!),
                      onTap: () => showInSheetOptionPicker<String?>(
                        ctx,
                        title: 'Hold Vacant Bed',
                        selectedValue: heldBedId,
                        options: [
                          const PickerOption<String?>(value: null, label: 'No Bed Held Yet'),
                          ...vacantBeds.map((b) => PickerOption<String?>(
                                value: b.id,
                                label: ctrl.bedLabelById(b.id),
                              )),
                        ],
                        onSelected: (v) => setS(() => heldBedId = v),
                      ),
                    ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: tokenCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Token Received (₹)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Visit Date / Notes')),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      Navigator.pop(ctx);
                      await _runWithFeedback(
                        context,
                        () => ctrl.addLead(
                          propertyId: propId,
                          name: nameCtrl.text,
                          phone: phoneCtrl.text,
                          source: 'Walk-in / Gate',
                          stage: stage,
                          heldBedId: heldBedId,
                          tokenAmount: double.tryParse(tokenCtrl.text) ?? 0,
                          notes: notesCtrl.text,
                        ),
                        okMsg: 'Enquiry saved!',
                      );
                    },
                    child: const Text('Save Enquiry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openCheckoutSuggestSheet(BuildContext context, String tenancyId, String name, String roomText) {
    final ctrl = widget.ctrl;
    final dedCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController();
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
                  Text('Initiate Checkout · $name', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  Text(roomText, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dedCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Suggested Damage / Notice Deduction (₹)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason / Room Condition Note')),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Room Inspection Evidence Photo');
                      if (b != null) setS(() => photoBytes = b);
                    },
                    icon: Icon(photoBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                    label: Text(
                      photoBytes != null
                          ? 'Evidence Photo Attached (${(photoBytes!.length / 1024).toStringAsFixed(0)} KB)'
                          : 'Capture Room Check Photo (Optional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _runWithFeedback(
                        context,
                        () => ctrl.submitCheckoutRecommendation(
                          tenancyId: tenancyId,
                          deduction: double.tryParse(dedCtrl.text) ?? 0,
                          reason: reasonCtrl.text,
                          photoBytes: photoBytes,
                        ),
                        okMsg: 'Sent for Owner approval!',
                      );
                    },
                    child: const Text('Submit Checkout for Owner Approval'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openAddNoticeSheet(BuildContext context) {
    final ctrl = widget.ctrl;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final propId = ctrl.activeCarePropertyId ?? (ctrl.properties.isNotEmpty ? ctrl.properties.first.id : null);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ctrl.t('notices'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Notice Title')),
                const SizedBox(height: 10),
                TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Announcement Message')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    await _runWithFeedback(
                      context,
                      () => ctrl.addNotice(title: titleCtrl.text, body: bodyCtrl.text, propertyId: propId),
                      okMsg: 'Notice published to PG residents!',
                    );
                  },
                  child: const Text('Publish Notice'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final primary = ctrl.brand.primaryColor;
    final timeFmt = DateFormat('dd MMM, hh:mm a');
    final activePropId = ctrl.activeCarePropertyId;

    final scopedComplaints = activePropId == null
        ? ctrl.complaints
        : ctrl.complaints.where((k) => k.propertyId == activePropId).toList();
    final openIssues = scopedComplaints.where((k) => k.status != 'resolved').toList();
    final resolvedIssues = scopedComplaints.where((k) => k.status == 'resolved').toList();
    final shownIssues = _issueFilter == 'open'
        ? openIssues
        : (_issueFilter == 'resolved' ? resolvedIssues : scopedComplaints);

    final scopedVisitors = activePropId == null
        ? ctrl.visitors
        : ctrl.visitors.where((v) => v.propertyId == activePropId).toList();
    final activeVisitors = scopedVisitors.where((v) => v.status == 'expected' || v.status == 'checked_in').toList();
    final pastVisitors = scopedVisitors.where((v) => v.status == 'checked_out' || v.status == 'denied').toList();
    final shownVisitors = _visitorFilter == 'active'
        ? activeVisitors
        : (_visitorFilter == 'checked_out' ? pastVisitors : scopedVisitors);

    final scopedLeads = activePropId == null
        ? ctrl.leads
        : ctrl.leads.where((l) => l.propertyId == activePropId).toList();

    final q = _checkoutQuery.trim().toLowerCase();
    final activeTenants = ctrl.tenancies.where((t) {
      if (t.status != 'active') return false;
      if (activePropId != null && t.propertyId != activePropId) return false;
      if (q.isEmpty) return true;
      return t.tenantName.toLowerCase().contains(q) ||
          ctrl.roomLabel(t.roomId).toLowerCase().contains(q) ||
          t.tenantPhone.contains(q);
    }).toList()
      ..sort((a, b) => ctrl.roomLabel(a.roomId).compareTo(ctrl.roomLabel(b.roomId)));

    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelPadding: const EdgeInsets.symmetric(horizontal: 14),
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            tabs: [
              Tab(text: 'Issues (${openIssues.length})'),
              Tab(text: 'Visitors (${activeVisitors.length})'),
              Tab(text: 'Enquiries (${scopedLeads.length})'),
              const Tab(text: 'Checkout'),
              const Tab(text: 'Notices'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // 1. ISSUES / COMPLAINTS
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text('Open (${openIssues.length})', style: const TextStyle(fontSize: 12)),
                            selected: _issueFilter == 'open',
                            onSelected: (_) => setState(() => _issueFilter = 'open'),
                          ),
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: Text('Resolved (${resolvedIssues.length})', style: const TextStyle(fontSize: 12)),
                            selected: _issueFilter == 'resolved',
                            onSelected: (_) => setState(() => _issueFilter = 'resolved'),
                          ),
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: const Text('All', style: TextStyle(fontSize: 12)),
                            selected: _issueFilter == 'all',
                            onSelected: (_) => setState(() => _issueFilter = 'all'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: shownIssues.isEmpty
                          ? Center(
                              child: Text(
                                _issueFilter == 'open' ? 'No open resident complaints.' : 'No complaints found.',
                                style: const TextStyle(color: AppTheme.textSecondary),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: shownIssues.length,
                              itemBuilder: (_, i) {
                                final k = shownIssues[i];
                                final roomTxt = k.roomId != null ? ctrl.roomLabel(k.roomId!) : 'Common Area';
                                final isUrgent = k.priority == 'urgent' || k.isSlaBreached;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: primary.withValues(alpha: 0.1),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  roomTxt,
                                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: primary),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  k.category,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                                ),
                                              ),
                                              StatusPill(
                                                text: k.isSlaBreached
                                                    ? 'SLA Overdue'
                                                    : (k.status == 'in_progress'
                                                        ? 'In Progress'
                                                        : (k.status == 'resolved' ? 'Resolved' : 'Open')),
                                                color: k.status == 'resolved'
                                                    ? AppTheme.success
                                                    : (isUrgent ? AppTheme.danger : AppTheme.warning),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(k.description, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Logged ${timeFmt.format(k.createdAt.toLocal())}${k.priority == 'urgent' ? ' · Urgent' : ''}',
                                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                          ),
                                          if (k.photoUrl.isNotEmpty || k.status != 'resolved') ...[
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              alignment: WrapAlignment.end,
                                              children: [
                                                if (k.photoUrl.isNotEmpty)
                                                  OutlinedButton.icon(
                                                    onPressed: () => showImagePreviewDialog(context, k.photoUrl, 'Complaint Photo'),
                                                    icon: const Icon(Icons.photo_outlined, size: 15),
                                                    label: const Text('Photo', style: TextStyle(fontSize: 12)),
                                                  ),
                                                if (k.status != 'in_progress' && k.status != 'resolved')
                                                  OutlinedButton(
                                                    onPressed: () => _runWithFeedback(
                                                      context,
                                                      () => ctrl.updateComplaintStatus(k.id, 'in_progress'),
                                                    ),
                                                    child: Text(ctrl.t('mark_in_progress'), style: const TextStyle(fontSize: 12)),
                                                  ),
                                                if (k.status != 'resolved')
                                                  FilledButton(
                                                    onPressed: () => _runWithFeedback(
                                                      context,
                                                      () => ctrl.updateComplaintStatus(k.id, 'resolved'),
                                                    ),
                                                    child: Text(ctrl.t('mark_resolved'), style: const TextStyle(fontSize: 12)),
                                                  ),
                                              ],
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
                ),

                // 2. VISITOR REGISTER
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  ChoiceChip(
                                    label: Text('Active (${activeVisitors.length})', style: const TextStyle(fontSize: 12)),
                                    selected: _visitorFilter == 'active',
                                    onSelected: (_) => setState(() => _visitorFilter = 'active'),
                                  ),
                                  const SizedBox(width: 6),
                                  ChoiceChip(
                                    label: const Text('Checked Out', style: TextStyle(fontSize: 12)),
                                    selected: _visitorFilter == 'checked_out',
                                    onSelected: (_) => setState(() => _visitorFilter = 'checked_out'),
                                  ),
                                  const SizedBox(width: 6),
                                  ChoiceChip(
                                    label: const Text('All', style: TextStyle(fontSize: 12)),
                                    selected: _visitorFilter == 'all',
                                    onSelected: (_) => setState(() => _visitorFilter = 'all'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () => _openAddVisitorSheet(context),
                            icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                            label: const Text('Log', style: TextStyle(fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: shownVisitors.isEmpty
                          ? const Center(
                              child: Text('No visitor entries for this filter.', style: TextStyle(color: AppTheme.textSecondary)),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: shownVisitors.length,
                              itemBuilder: (_, i) {
                                final v = shownVisitors[i];
                                final Color stCol = v.status == 'checked_in'
                                    ? AppTheme.success
                                    : (v.status == 'expected' ? primary : AppTheme.textSecondary);
                                final String stTxt = v.status == 'checked_in'
                                    ? 'Inside Now'
                                    : (v.status == 'expected' ? 'Expected' : 'Checked Out');
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        v.visitorName,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    StatusPill(text: stTxt, color: stCol),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${v.visitorPhone.isNotEmpty ? '${v.visitorPhone} · ' : ''}${v.purpose.isNotEmpty ? v.purpose : 'PG Visit'}',
                                                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                                                ),
                                                Text(
                                                  timeFmt.format(v.expectedAt.toLocal()),
                                                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (v.status == 'expected')
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: AppTheme.success,
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                              onPressed: () => _runWithFeedback(
                                                context,
                                                () => ctrl.updateVisitorStatus(v.id, 'checked_in'),
                                              ),
                                              child: const Text('Mark In', style: TextStyle(fontSize: 12)),
                                            )
                                          else if (v.status == 'checked_in')
                                            OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: AppTheme.warning,
                                                side: const BorderSide(color: AppTheme.warning),
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                              onPressed: () => _runWithFeedback(
                                                context,
                                                () => ctrl.updateVisitorStatus(v.id, 'checked_out'),
                                              ),
                                              child: const Text('Mark Out', style: TextStyle(fontSize: 12)),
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

                // 3. WALK-IN ENQUIRIES & BED HOLDS (Owned by Caretaker at PG Gate)
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openAddLeadSheet(context),
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                          label: const Text('Log Walk-in Enquiry / Hold'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: scopedLeads.isEmpty
                          ? const Center(
                              child: Text('No enquiries or bed holds yet.', style: TextStyle(color: AppTheme.textSecondary)),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: scopedLeads.length,
                              itemBuilder: (_, i) {
                                final l = scopedLeads[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    child: ListTile(
                                      title: Text('${l.name} · ${l.phone}',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                      subtitle: Text(
                                        '${l.stage.toUpperCase()}${l.tokenAmount > 0 ? ' · Token ${inrFormat.format(l.tokenAmount)}' : ''}${l.heldBedId != null ? ' · Held ${ctrl.bedLabelById(l.heldBedId)}' : ''}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      trailing: PopupMenuButton<String>(
                                        onSelected: (st) => _runWithFeedback(
                                          context,
                                          () => ctrl.updateLeadStage(l.id, st),
                                        ),
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'visit_scheduled', child: Text('Visit Scheduled')),
                                          PopupMenuItem(value: 'token_hold', child: Text('Token Hold')),
                                          PopupMenuItem(value: 'converted', child: Text('Converted ✓')),
                                          PopupMenuItem(value: 'lost', child: Text('Lost')),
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

                // 4. TENANT CHECKOUT
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: TextField(
                        onChanged: (v) => setState(() => _checkoutQuery = v),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search_rounded, size: 19),
                          hintText: 'Search active resident or room # for checkout...',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                    Expanded(
                      child: activeTenants.isEmpty
                          ? const Center(
                              child: Text('No active residents found.', style: TextStyle(color: AppTheme.textSecondary)),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: activeTenants.length,
                              itemBuilder: (_, i) {
                                final ten = activeTenants[i];
                                final roomTxt = '${ctrl.roomLabel(ten.roomId)} · Deposit ${inrFormat.format(ten.securityDeposit)}';
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    child: ListTile(
                                      title: Text(ten.tenantName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                      subtitle: Text(roomTxt, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                                      trailing: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppTheme.danger,
                                          side: BorderSide(color: AppTheme.danger.withValues(alpha: 0.45)),
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        ),
                                        onPressed: () => _openCheckoutSuggestSheet(context, ten.id, ten.tenantName, roomTxt),
                                        child: const Text('Checkout', style: TextStyle(fontSize: 12)),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),

                // 5. NOTICES
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openAddNoticeSheet(context),
                          icon: const Icon(Icons.campaign_outlined, size: 18),
                          label: const Text('Publish PG Notice'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ctrl.notices.isEmpty
                          ? const Center(
                              child: Text('No notices published yet.', style: TextStyle(color: AppTheme.textSecondary)),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: ctrl.notices.length,
                              itemBuilder: (_, i) {
                                final n = ctrl.notices[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    child: ListTile(
                                      leading: Icon(Icons.campaign_rounded, color: primary),
                                      title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                      subtitle: Text('${n.body}\n${DateFormat('dd MMM yyyy').format(n.createdAt.toLocal())}',
                                          style: const TextStyle(fontSize: 12)),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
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
