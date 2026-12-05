import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_controller.dart';
import '../../core/billing_math.dart';
import '../../core/models.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class TenantProfileScreen extends StatelessWidget {
  final AppController ctrl;
  final PgTenancy tenancy;
  final VoidCallback? onTransferBed;
  final VoidCallback? onSettleDeposit;
  final VoidCallback? onEnableLogin;

  const TenantProfileScreen({
    super.key,
    required this.ctrl,
    required this.tenancy,
    this.onTransferBed,
    this.onSettleDeposit,
    this.onEnableLogin,
  });

  Future<void> _callNumber(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    await launchUrl(Uri.parse('tel:+91$clean'), mode: LaunchMode.externalApplication);
  }

  void _openUnifiedEditSheet(BuildContext context, PgTenancy ten) {
    final existingMember = ten.tenantUserId == null
        ? null
        : ctrl.members.where((m) => m.userId == ten.tenantUserId).firstOrNull;
    final nameCtrl = TextEditingController(text: ten.tenantName);
    final phoneCtrl = TextEditingController(text: ten.tenantPhone);
    final emailCtrl = TextEditingController(text: existingMember?.recoveryEmail ?? '');
    final passCtrl = TextEditingController();
    final rentCtrl = TextEditingController(text: ten.monthlyRent.toStringAsFixed(0));
    final pgGrace = ctrl.graceDaysForProperty(ten.propertyId);
    String cycle = ten.billingCycle;
    DateTime joinDate = ten.joinDate;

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
                  Text(
                    'Edit Resident · ${ten.tenantName}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ctrl.propertyName(ten.propertyId)} · ${ctrl.bedLabelById(ten.bedId)}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  const Text('Contact & App Login',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Resident Full Name'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: '10-Digit Mobile Number (Login ID)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email (Optional)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: passCtrl,
                    decoration: InputDecoration(
                      labelText: ten.tenantUserId != null
                          ? 'New Login PIN / Password (Optional)'
                          : 'Set Login PIN / Password (Optional, min 6 chars)',
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Rent & Billing Cycle',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: rentCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: ctrl.t('monthly_rent')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: joinDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(const Duration(days: 30)),
                            );
                            if (picked != null) setS(() => joinDate = picked);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Joining Date',
                              suffixIcon: Icon(Icons.calendar_today_outlined, size: 17),
                            ),
                            child: Text(DateFormat('dd MMM yy').format(joinDate), style: const TextStyle(fontSize: 13.5)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('1st – 1st (Calendar)', style: TextStyle(fontSize: 12)),
                        selected: cycle == 'first_to_first',
                        onSelected: (_) => setS(() => cycle = 'first_to_first'),
                      ),
                      ChoiceChip(
                        label: const Text('Join-to-Join Date', style: TextStyle(fontSize: 12)),
                        selected: cycle == 'join_date',
                        onSelected: (_) => setS(() => cycle = 'join_date'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final newRent = double.tryParse(rentCtrl.text.trim()) ?? ten.monthlyRent;
                      try {
                        await ctrl.updateTenantRules(
                          tenancyId: ten.id,
                          billingCycle: cycle,
                          monthlyRent: newRent,
                          graceDays: pgGrace,
                          joinDate: joinDate,
                        );
                        await ctrl.updateTenantCredentials(
                          tenancy: ten,
                          fullName: nameCtrl.text,
                          phone: phoneCtrl.text,
                          email: emailCtrl.text,
                          newPassword: passCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) showSnack(context, 'Resident details & rent updated!');
                      } catch (e) {
                        if (ctx.mounted) {
                          showSnack(ctx, e.toString().replaceFirst('Exception: ', ''), isError: true);
                        }
                      }
                    },
                    child: const Text('Save All Changes'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openUploadKycSheet(BuildContext context, PgTenancy ten) {
    String docType = 'kyc_meta';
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
                  Text(
                    'Upload KYC / Doc · ${ten.tenantName}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      ('kyc_meta', 'Aadhaar / ID KYC'),
                      ('agreement', 'Rent Agreement'),
                      ('other', 'Police Verification / Other'),
                    ].map((item) {
                      return ChoiceChip(
                        label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                        selected: docType == item.$1,
                        onSelected: (_) => setS(() => docType = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Document Title (e.g. Aadhaar Front, Signed Agreement)'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Select / Capture Document');
                      if (b != null) setS(() => docBytes = b);
                    },
                    icon: Icon(docBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                    label: Text(docBytes != null ? 'Document Attached ✓' : 'Select / Capture Document'),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: (docBytes == null)
                        ? null
                        : () async {
                            final title = titleCtrl.text.trim().isEmpty
                                ? (docType == 'agreement' ? 'Rental Agreement' : 'Tenant KYC Document')
                                : titleCtrl.text.trim();
                            Navigator.pop(ctx);
                            try {
                              await ctrl.uploadDocument(
                                title: title,
                                docType: docType,
                                fileBytes: docBytes!,
                                propertyId: ten.propertyId,
                                tenancyId: ten.id,
                              );
                              if (context.mounted) showSnack(context, 'Document saved to ${ten.tenantName} profile!');
                            } catch (e) {
                              if (context.mounted) showSnack(context, e.toString(), isError: true);
                            }
                          },
                    child: const Text('Save Document'),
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
    final primary = ctrl.brand.primaryColor;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final ten = ctrl.tenancyById(tenancy.id) ?? tenancy;
        final docs = ctrl.documents.where((d) => d.tenancyId == ten.id).toList();
        final invs = ctrl.invoices.where((i) => i.tenancyId == ten.id).toList()
          ..sort((a, b) => b.billingMonth.compareTo(a.billingMonth));
        final pays = ctrl.payments.where((p) => p.tenancyId == ten.id).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final roomComplaints = ctrl.complaints.where((cm) => cm.roomId == ten.roomId).toList();
        final leaves = ctrl.leaveRequests.where((lv) => lv.tenancyId == ten.id).toList();
        final totalDue = invs.fold<double>(0, (s, i) => s + i.balanceDue);
        final pgGrace = ctrl.graceDaysForProperty(ten.propertyId);

        final Color stColor = ten.status == 'active'
            ? AppTheme.success
            : (ten.status == 'notice' ? AppTheme.warning : AppTheme.textSecondary);
        final bool hasLogin = ten.tenantUserId != null;

        return Scaffold(
          appBar: AppBar(
            title: Text(ten.tenantName),
            actions: [
              IconButton(
                tooltip: 'Edit Resident, Contact & Rent',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _openUnifiedEditSheet(context, ten),
              ),
              if (ten.tenantPhone.isNotEmpty)
                IconButton(
                  tooltip: 'Call Resident',
                  icon: const Icon(Icons.call_outlined),
                  onPressed: () => _callNumber(ten.tenantPhone),
                ),
              if (ten.tenantPhone.isNotEmpty)
                IconButton(
                  tooltip: 'WhatsApp',
                  icon: const WhatsAppIcon(size: 20, color: AppTheme.success),
                  onPressed: () => ctrl.shareOnWhatsApp(
                    phone: ten.tenantPhone,
                    message:
                        'Hi ${ten.tenantName}, ${ctrl.brand.appName} (${ctrl.bedLabelById(ten.bedId)}).',
                  ),
                ),
            ],
          ),
          body: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                // Clean Senior-UX Header Card: PG/Room + 1 Status Pill -> Contact/Login Line -> Metrics Strip
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              '${ctrl.propertyName(ten.propertyId)} · ${ctrl.bedLabelById(ten.bedId)}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusPill(text: ten.status.replaceAll('_', ' ').toUpperCase(), color: stColor),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.phone_outlined, size: 14, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            ten.tenantPhone.isNotEmpty ? ten.tenantPhone : 'No mobile saved',
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                          ),
                          const Text('  ·  ', style: TextStyle(color: AppTheme.textMuted)),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: hasLogin ? AppTheme.success : AppTheme.warning,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              hasLogin ? 'App Login Active' : 'No App Login',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: hasLogin ? AppTheme.success : AppTheme.warning,
                              ),
                            ),
                          ),
                          if (!hasLogin && onEnableLogin != null)
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                              ),
                              onPressed: onEnableLogin,
                              child: const Text('Enable →', style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.daylightCanvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.surfaceBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _MetricMini(label: 'Rent / mo', value: inrFormat.format(ten.monthlyRent)),
                            ),
                            Expanded(
                              child: _MetricMini(label: 'Deposit', value: inrFormat.format(ten.securityDeposit)),
                            ),
                            Expanded(
                              child: _MetricMini(
                                label: 'Pending Dues',
                                value: inrFormat.format(totalDue),
                                valueColor: totalDue > 0 ? AppTheme.danger : AppTheme.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                TabBar(
                  labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12.5),
                  tabs: [
                    Tab(text: 'Ledger (${invs.length})'),
                    Tab(text: 'Issues (${roomComplaints.length + leaves.length})'),
                    Tab(text: 'KYC (${docs.length})'),
                  ],
                ),

                Expanded(
                  child: TabBarView(
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      // TAB 1: LEDGER (Rent Invoices & Payment History)
                      ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Text('Monthly Invoices',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          if (invs.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No invoices generated for this resident yet.',
                                    style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                              ),
                            )
                          else
                            ...invs.map((inv) {
                              final isPaid = inv.balanceDue <= 0;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${inv.billingMonth} · Total ${inrFormat.format(inv.totalAmount)}',
                                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                            StatusPill(
                                              text: isPaid ? 'Paid ✓' : 'Due ${inrFormat.format(inv.balanceDue)}',
                                              color: isPaid ? AppTheme.success : AppTheme.danger,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Rent ${inrFormat.format(inv.rentAmount)} + Elec ${inrFormat.format(inv.electricityAmount)} · Paid ${inrFormat.format(inv.paidAmount)}',
                                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          const SizedBox(height: 12),
                          const Text('Payments & Receipts',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          if (pays.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No UPI/bank payments recorded yet.',
                                    style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                              ),
                            )
                          else
                            ...pays.map((p) {
                              final pCol = p.status == 'verified'
                                  ? AppTheme.success
                                  : (p.status == 'flagged' ? AppTheme.danger : AppTheme.warning);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${inrFormat.format(p.amount)} · ${p.mode.toUpperCase()}',
                                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                            StatusPill(text: p.status.toUpperCase(), color: pCol),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${DateFormat('dd MMM yy').format(p.createdAt.toLocal())}${p.utrNumber.isNotEmpty ? ' · Ref: ${p.utrNumber}' : ''}${p.receiptNo.isNotEmpty ? ' · ${p.receiptNo}' : ''}',
                                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),

                      // TAB 2: ISSUES (Room Transfer, Deposit Settlement, Complaints & Leaves)
                      ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if ((onTransferBed != null || onSettleDeposit != null) && ten.status != 'checked_out') ...[
                            const Text('Stay Actions',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (onTransferBed != null)
                                  OutlinedButton.icon(
                                    onPressed: onTransferBed,
                                    icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                                    label: Text(ctrl.t('room_transfer')),
                                  ),
                                if (onSettleDeposit != null)
                                  OutlinedButton.icon(
                                    onPressed: onSettleDeposit,
                                    icon: const Icon(Icons.account_balance_rounded, size: 16, color: AppTheme.danger),
                                    label: Text(ctrl.t('deposit_settlement')),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                          const Text('Room Complaints',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          if (roomComplaints.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(14),
                                child: Text('No complaints logged for this room.',
                                    style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                              ),
                            )
                          else
                            ...roomComplaints.map((cm) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${cm.category} · ${cm.priority.toUpperCase()}',
                                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                                ),
                                              ),
                                              StatusPill(
                                                text: cm.status.toUpperCase(),
                                                color: cm.status == 'resolved' ? AppTheme.success : AppTheme.warning,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(cm.description, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                                        ],
                                      ),
                                    ),
                                  ),
                                )),
                          const SizedBox(height: 12),
                          const Text('Leave Notices',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          if (leaves.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(14),
                                child: Text('No leave requests submitted.',
                                    style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                              ),
                            )
                          else
                            ...leaves.map((lv) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${DateFormat('dd MMM').format(lv.fromDate)} – ${DateFormat('dd MMM yy').format(lv.toDate)}',
                                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                                ),
                                              ),
                                              StatusPill(text: lv.status.toUpperCase(), color: primary),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(lv.reason, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                                        ],
                                      ),
                                    ),
                                  ),
                                )),
                        ],
                      ),

                      // TAB 3: KYC (Stay Details, Billing Rules & Uploaded KYC Documents)
                      ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Stay & Billing Rules',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 8),
                                  _kvRow('Joined On', DateFormat('dd MMM yyyy').format(ten.joinDate)),
                                  _kvRow(
                                    'Billing Cycle',
                                    ten.billingCycle == 'first_to_first' ? '1st – 1st (Calendar)' : 'Join-to-Join Date',
                                  ),
                                  _kvRow('Grace Buffer', '$pgGrace days'),
                                  const SizedBox(height: 4),
                                  Text(
                                    BillingMath.cycleSummary(
                                      joinDate: ten.joinDate,
                                      billingCycle: ten.billingCycle,
                                      graceDays: pgGrace,
                                    ),
                                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('KYC & Agreement Documents',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              TextButton.icon(
                                onPressed: () => _openUploadKycSheet(context, ten),
                                icon: const Icon(Icons.upload_file_rounded, size: 17),
                                label: const Text('Upload KYC'),
                              ),
                            ],
                          ),
                          if (docs.isEmpty)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    const Text(
                                      'No Aadhaar, ID proof, or agreement uploaded for this resident yet.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                                    ),
                                    const SizedBox(height: 10),
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(backgroundColor: primary),
                                      onPressed: () => _openUploadKycSheet(context, ten),
                                      icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                                      label: const Text('Upload Resident KYC'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ...docs.map((d) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          Icon(
                                            d.docType == 'agreement' ? Icons.description_outlined : Icons.badge_outlined,
                                            color: primary,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(d.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                                Text(d.docType.toUpperCase(), style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
                                              ],
                                            ),
                                          ),
                                          if (d.fileUrl.isNotEmpty)
                                            TextButton(
                                              onPressed: () => showImagePreviewDialog(context, d.fileUrl, d.title),
                                              child: const Text('View'),
                                            ),
                                        ],
                                      ),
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
          ),
        );
      },
    );
  }
}

class _MetricMini extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _MetricMini({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppTheme.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

Widget _kvRow(String label, String val) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              val,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
