import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/pdf_receipt_generator.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerFinanceScreen extends StatefulWidget {
  final AppController ctrl;
  const OwnerFinanceScreen({super.key, required this.ctrl});

  @override
  State<OwnerFinanceScreen> createState() => _OwnerFinanceScreenState();
}

class _OwnerFinanceScreenState extends State<OwnerFinanceScreen> {
  String _invoiceFilter = 'all';
  String _monthFilter = DateFormat('yyyy-MM').format(DateTime.now());

  List<({String key, String label})> _monthOptions() {
    final ctrl = widget.ctrl;
    final recorded = <String>{};
    final ymPattern = RegExp(r'^\d{4}-\d{2}$');

    void addIfValid(String m) {
      if (ymPattern.hasMatch(m)) recorded.add(m);
    }

    for (final inv in ctrl.invoices) {
      addIfValid(inv.billingMonth);
    }
    for (final p in ctrl.payments) {
      if (p.status == 'verified') {
        addIfValid(DateFormat('yyyy-MM').format(p.createdAt.toLocal()));
      }
    }
    for (final e in ctrl.staffExpenses) {
      addIfValid(e.expenseMonth);
    }
    for (final c in ctrl.cashEntries) {
      if (c.entryType == 'expense') {
        addIfValid(DateFormat('yyyy-MM').format(c.createdAt.toLocal()));
      }
    }

    if (recorded.isEmpty) {
      recorded.add(DateFormat('yyyy-MM').format(DateTime.now()));
    }

    final sortedKeys = recorded.toList()..sort((a, b) => b.compareTo(a));
    return [
      if (sortedKeys.length > 1) (key: 'all', label: 'All Months'),
      for (final key in sortedKeys) (key: key, label: _formatMonthKey(key)),
    ];
  }

  String _formatMonthKey(String key) {
    if (key == 'all') return 'All Months';
    final parts = key.split('-');
    if (parts.length == 2) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (y != null && m != null) {
        return DateFormat('MMM yyyy').format(DateTime(y, m));
      }
    }
    return key;
  }

  static const _staffCategories = [
    ('caretaker_salary', 'Caretaker Salary'),
    ('cook_salary', 'Cook / Housekeeping'),
    ('building_lease', 'Building Lease / EMI'),
    ('electricity_main', 'Main Electricity Bill'),
    ('wifi_internet', 'Wi-Fi / Broadband'),
    ('maintenance', 'Maintenance / Repair'),
    ('other', 'Other'),
  ];

  void _openAddStaffExpenseSheet(BuildContext context) {
    final ctrl = widget.ctrl;
    if (ctrl.properties.isEmpty) return;
    String propId = ctrl.properties.first.id;
    String cat = 'caretaker_salary';
    String mode = 'upi';
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    Uint8List? receiptBytes;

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
                  const Text('Log Salary or Building Expense', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  const Text('Property',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ctrl.properties
                        .map((p) => ChoiceChip(
                              label: Text(p.name, style: const TextStyle(fontSize: 12)),
                              selected: propId == p.id,
                              onSelected: (_) => setS(() => propId = p.id),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  const Text('Category',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _staffCategories
                        .map((c) => ChoiceChip(
                              label: Text(c.$2, style: const TextStyle(fontSize: 12)),
                              selected: cat == c.$1,
                              onSelected: (_) => setS(() => cat = c.$1),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Paid To (Staff / Vendor Name)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Amount (₹)'),
                  ),
                  const SizedBox(height: 10),
                  const Text('Payment Mode',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Bank / UPI', style: TextStyle(fontSize: 12)),
                        selected: mode == 'upi',
                        onSelected: (_) => setS(() => mode = 'upi'),
                      ),
                      ChoiceChip(
                        label: const Text('Cash', style: TextStyle(fontSize: 12)),
                        selected: mode == 'cash',
                        onSelected: (_) => setS(() => mode = 'cash'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Attach Bill / Receipt');
                      if (b != null) setS(() => receiptBytes = b);
                    },
                    icon: Icon(receiptBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                    label: Text(
                      receiptBytes != null
                          ? 'Receipt Attached (${(receiptBytes!.length / 1024).toStringAsFixed(0)} KB)'
                          : 'Attach Bill Photo',
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      final amt = double.tryParse(amtCtrl.text);
                      if (amt == null || amt <= 0) return;
                      Navigator.pop(ctx);
                      await ctrl.addStaffExpense(
                        propertyId: propId,
                        category: cat,
                        staffOrVendorName: nameCtrl.text.trim().isEmpty ? cat.replaceAll('_', ' ') : nameCtrl.text,
                        amount: amt,
                        paymentMode: mode,
                        notes: notesCtrl.text,
                        receiptBytes: receiptBytes,
                      );
                      if (context.mounted) showSnack(context, 'Expense saved!');
                    },
                    child: const Text('Save Expense'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openInvoiceDetailSheet(PgInvoice inv, PgTenancy? ten) {
    final ctrl = widget.ctrl;
    final isPaid = inv.balanceDue <= 0;
    final roomTxt = ten != null ? ctrl.roomLabel(ten.roomId) : '-';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${ten?.tenantName ?? 'Tenant'} · $roomTxt',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                  StatusPill(
                    text: isPaid ? 'Paid ✓' : 'Due ${inrFormat.format(inv.balanceDue)}',
                    color: isPaid ? AppTheme.success : AppTheme.warning,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _detailRow('Property', ctrl.propertyName(inv.propertyId)),
              _detailRow('Billing Month', inv.billingMonth),
              _detailRow('Monthly Rent', inrFormat.format(inv.rentAmount)),
              _detailRow('Electricity Split', inrFormat.format(inv.electricityAmount)),
              if (inv.lateFee > 0) _detailRow('Late Fee', inrFormat.format(inv.lateFee)),
              _detailRow('Total Billed', inrFormat.format(inv.totalAmount)),
              _detailRow('Paid So Far', inrFormat.format(inv.paidAmount)),
              _detailRow('Balance Due', inrFormat.format(inv.balanceDue)),
              const SizedBox(height: 14),
              if (isPaid)
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    PdfReceiptGenerator.shareRentReceipt(
                      pgBrandName: ctrl.brand.appName,
                      propertyName: ctrl.propertyName(inv.propertyId),
                      tenantName: ten?.tenantName ?? 'Tenant',
                      tenantPhone: ten?.tenantPhone ?? '',
                      roomAndBed: roomTxt,
                      billingMonth: inv.billingMonth,
                      rentAmount: inv.rentAmount,
                      electricityAmount: inv.electricityAmount,
                      totalPaid: inv.paidAmount,
                      receiptNo: inv.id.substring(0, 8).toUpperCase(),
                      paymentMode: 'Verified UPI / Cash',
                      utrNumber: '',
                      status: 'PAID',
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Download / Share PDF Receipt'),
                )
              else
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ctrl.shareOnWhatsApp(
                      phone: ten?.tenantPhone ?? '',
                      message:
                          'Hi ${ten?.tenantName ?? ''}, reminder for ${inv.billingMonth} rent due ${inrFormat.format(inv.balanceDue)} (${ctrl.brand.appName}).',
                    );
                  },
                  icon: const WhatsAppIcon(size: 18, color: Colors.white),
                  label: const Text('Send Payment Reminder on WhatsApp'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openExpenseDetailSheet({
    required String title,
    required String subtitle,
    required double amount,
    required String property,
    required String category,
    required String mode,
    required String note,
    required String dateStr,
    required String receiptUrl,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(height: 8),
              Text(
                inrFormat.format(amount),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.danger,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              _detailRow('Property', property),
              _detailRow('Category', category),
              _detailRow('Mode', mode),
              _detailRow('Logged', dateStr),
              _detailRow('Notes', note.isEmpty ? '-' : note),
              if (receiptUrl.isNotEmpty) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showImagePreviewDialog(context, receiptUrl, title);
                  },
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: const Text('View Bill / Receipt Photo'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(k, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
          ),
          Expanded(
            child: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final primary = ctrl.brand.primaryColor;

    final monthOpts = _monthOptions();
    final effectiveFilter = monthOpts.any((m) => m.key == _monthFilter)
        ? _monthFilter
        : monthOpts.firstWhere((m) => m.key != 'all', orElse: () => monthOpts.first).key;
    final isAllMonths = effectiveFilter == 'all';

    final monthInvoices = isAllMonths
        ? ctrl.invoices
        : ctrl.invoices.where((inv) => inv.billingMonth == effectiveFilter).toList();
    final monthPayments = isAllMonths
        ? ctrl.payments.where((p) => p.status == 'verified').toList()
        : ctrl.payments
            .where((p) => p.status == 'verified' && DateFormat('yyyy-MM').format(p.createdAt.toLocal()) == effectiveFilter)
            .toList();
    final monthStaffExpenses = isAllMonths
        ? ctrl.staffExpenses
        : ctrl.staffExpenses.where((e) => e.expenseMonth == effectiveFilter).toList();
    final monthCashExpenses = (isAllMonths
            ? ctrl.cashEntries.where((e) => e.entryType == 'expense')
            : ctrl.cashEntries.where(
                (e) => e.entryType == 'expense' && DateFormat('yyyy-MM').format(e.createdAt.toLocal()) == effectiveFilter))
        .toList();

    final income = monthPayments.fold(0.0, (s, p) => s + p.amount);
    final staffExp = monthStaffExpenses.fold(0.0, (s, e) => s + e.amount);
    final pettyCashExp = monthCashExpenses.fold(0.0, (s, e) => s + e.amount);
    final totalExp = staffExp + pettyCashExp;
    final net = income - totalExp;

    final filteredInvoices = monthInvoices.where((inv) {
      if (_invoiceFilter == 'pending') return inv.balanceDue > 0;
      if (_invoiceFilter == 'paid') return inv.balanceDue <= 0;
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                const Text(
                  'Billing Period',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: effectiveFilter,
                      isDense: true,
                      borderRadius: BorderRadius.circular(14),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppTheme.textSecondary),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      items: monthOpts
                          .map((m) => DropdownMenuItem<String>(value: m.key, child: Text(m.label)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _monthFilter = v);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.obsidianMetalCard(primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isAllMonths ? 'ALL-TIME NET SUMMARY' : '${_formatMonthKey(effectiveFilter).toUpperCase()} NET SUMMARY',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: () => _openAddStaffExpenseSheet(context),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Log Expense', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  Text(
                    inrFormat.format(net),
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Collected: ${inrFormat.format(income)}',
                        style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                      Text(
                        'Expenses: ${inrFormat.format(totalExp)}',
                        style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          TabBar(
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: [
              Tab(text: 'Rent Ledger (${monthInvoices.length})'),
              Tab(text: 'Expenses (${monthStaffExpenses.length + monthCashExpenses.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // TAB 1: Rent Invoices (Receipts generated ONLY when fully paid!)
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Row(
                        children: [
                          for (final f in [('all', 'All'), ('pending', 'Pending'), ('paid', 'Paid')])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(f.$2, style: const TextStyle(fontSize: 12)),
                                selected: _invoiceFilter == f.$1,
                                onSelected: (_) => setState(() => _invoiceFilter = f.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filteredInvoices.isEmpty
                          ? const Center(
                              child: Text('No rent invoices in this filter.', style: TextStyle(color: AppTheme.textSecondary)),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredInvoices.length,
                              itemBuilder: (_, i) {
                                final inv = filteredInvoices[i];
                                final ten = ctrl.tenancyById(inv.tenancyId);
                                final isPaid = inv.balanceDue <= 0;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Card(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => _openInvoiceDetailSheet(inv, ten),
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
                                                    '${ten?.tenantName ?? 'Tenant'} · ${ten != null ? ctrl.roomLabel(ten.roomId) : '-'}',
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                                  ),
                                                ),
                                                StatusPill(
                                                  text: isPaid ? 'Paid ✓' : 'Due ${inrFormat.format(inv.balanceDue)}',
                                                  color: isPaid ? AppTheme.success : AppTheme.warning,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${inv.billingMonth} · Rent ${inrFormat.format(inv.rentAmount)}${inv.electricityAmount > 0 ? ' + Elec ${inrFormat.format(inv.electricityAmount)}' : ''}',
                                              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                if (isPaid)
                                                  OutlinedButton.icon(
                                                    style: OutlinedButton.styleFrom(
                                                      visualDensity: VisualDensity.compact,
                                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                    ),
                                                    onPressed: () {
                                                      PdfReceiptGenerator.shareRentReceipt(
                                                        pgBrandName: ctrl.brand.appName,
                                                        propertyName: ctrl.propertyName(inv.propertyId),
                                                        tenantName: ten?.tenantName ?? 'Tenant',
                                                        tenantPhone: ten?.tenantPhone ?? '',
                                                        roomAndBed: ten != null ? ctrl.roomLabel(ten.roomId) : '-',
                                                        billingMonth: inv.billingMonth,
                                                        rentAmount: inv.rentAmount,
                                                        electricityAmount: inv.electricityAmount,
                                                        totalPaid: inv.paidAmount,
                                                        receiptNo: inv.id.substring(0, 8).toUpperCase(),
                                                        paymentMode: 'Verified UPI / Cash',
                                                        utrNumber: '',
                                                        status: 'PAID',
                                                      );
                                                    },
                                                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
                                                    label: const Text('PDF Receipt', style: TextStyle(fontSize: 12)),
                                                  )
                                                else
                                                  Text(
                                                    'Receipt unlocks once paid',
                                                    style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                                                  ),
                                                const Spacer(),
                                                if (!isPaid)
                                                  TextButton.icon(
                                                    onPressed: () {
                                                      ctrl.shareOnWhatsApp(
                                                        phone: ten?.tenantPhone ?? '',
                                                        message:
                                                            'Hi ${ten?.tenantName ?? ''}, reminder for ${inv.billingMonth} rent due ${inrFormat.format(inv.balanceDue)} (${ctrl.brand.appName}).',
                                                      );
                                                    },
                                                    icon: const WhatsAppIcon(size: 15, color: AppTheme.success),
                                                    label: const Text('Remind', style: TextStyle(fontSize: 12, color: AppTheme.success)),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),

                // TAB 2: Owner Staff Payroll + Caretaker Petty Cash Expenses (Clickable!)
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (monthStaffExpenses.isEmpty && monthCashExpenses.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text('No expenses recorded for this period.', style: TextStyle(color: AppTheme.textSecondary)),
                        ),
                      ),
                    ...monthStaffExpenses.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              onTap: () => _openExpenseDetailSheet(
                                title: e.staffOrVendorName,
                                subtitle: 'Owner Payroll / Property Expense',
                                amount: e.amount,
                                property: ctrl.propertyName(e.propertyId),
                                category: e.category.replaceAll('_', ' ').toUpperCase(),
                                mode: e.paymentMode.toUpperCase(),
                                note: e.notes,
                                dateStr: e.expenseMonth,
                                receiptUrl: e.receiptUrl,
                              ),
                              title: Text(
                                '${e.staffOrVendorName} · ${inrFormat.format(e.amount)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                '${ctrl.propertyName(e.propertyId)} · ${e.category.replaceAll('_', ' ')} (${e.paymentMode.toUpperCase()})',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                              trailing: Icon(
                                e.receiptUrl.isNotEmpty ? Icons.receipt_long_rounded : Icons.chevron_right_rounded,
                                size: 19,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        )),
                    ...monthCashExpenses.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              onTap: () => _openExpenseDetailSheet(
                                title: 'Caretaker Expense · ${e.category.replaceAll('_', ' ').toUpperCase()}',
                                subtitle: 'Petty Cash Ledger',
                                amount: e.amount,
                                property: ctrl.propertyName(e.propertyId),
                                category: e.category.replaceAll('_', ' ').toUpperCase(),
                                mode: 'PETTY CASH',
                                note: e.description,
                                dateStr: DateFormat('dd MMM yyyy, hh:mm a').format(e.createdAt.toLocal()),
                                receiptUrl: e.receiptUrl,
                              ),
                              title: Text(
                                'Caretaker Expense · ${inrFormat.format(e.amount)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                '${ctrl.propertyName(e.propertyId)} · ${e.description}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                              trailing: Icon(
                                e.receiptUrl.isNotEmpty ? Icons.receipt_long_rounded : Icons.chevron_right_rounded,
                                size: 19,
                                color: AppTheme.textSecondary,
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
    );
  }
}
