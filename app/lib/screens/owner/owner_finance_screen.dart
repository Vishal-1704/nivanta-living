import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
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

  void _openAddStaffExpenseSheet(BuildContext context) {
    final ctrl = widget.ctrl;
    if (ctrl.properties.isEmpty) return;
    String propId = ctrl.properties.first.id;
    String cat = 'Caretaker Salary';
    String mode = 'bank';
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
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Log Salary or Building Expense', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: propId,
                  isExpanded: true,
                  items: ctrl.properties
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setS(() => propId = v!),
                  decoration: const InputDecoration(labelText: 'Property'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: cat,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'Caretaker Salary', child: Text('Caretaker Salary')),
                    DropdownMenuItem(value: 'Cook / Housekeeping Salary', child: Text('Cook / Housekeeping Salary')),
                    DropdownMenuItem(value: 'Building Lease / EMI', child: Text('Building Lease / EMI')),
                    DropdownMenuItem(value: 'Main Discom Electricity Bill', child: Text('Main Electricity Bill')),
                    DropdownMenuItem(value: 'Wi-Fi / Broadband', child: Text('Wi-Fi / Broadband')),
                    DropdownMenuItem(value: 'Major Maintenance / Capex', child: Text('Maintenance / Repair')),
                  ],
                  onChanged: (v) => setS(() => cat = v!),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Paid To (Staff / Vendor Name)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amtCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Amount (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: mode,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'bank', child: Text('Bank / UPI')),
                          DropdownMenuItem(value: 'cash', child: Text('Cash')),
                        ],
                        onChanged: (v) => setS(() => mode = v!),
                        decoration: const InputDecoration(labelText: 'Mode'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final b = await pickAndCompressPhoto(ctx, title: 'Attach Bill / Receipt');
                    if (b != null) setS(() => receiptBytes = b);
                  },
                  icon: Icon(receiptBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                  label: Text(receiptBytes != null ? 'Receipt Attached ✓' : 'Attach Bill Photo'),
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
                      staffOrVendorName: nameCtrl.text.trim().isEmpty ? cat : nameCtrl.text,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final income = ctrl.totalCollectedThisMonth;
    final staffExp = ctrl.totalExpenses;
    final pettyCashExp = ctrl.cashEntries
        .where((e) => e.entryType == 'expense')
        .fold(0.0, (s, e) => s + e.amount);
    final totalExp = staffExp + pettyCashExp;
    final net = income - totalExp;
    final primary = ctrl.brand.primaryColor;

    final filteredInvoices = ctrl.invoices.where((inv) {
      if (_invoiceFilter == 'pending') return inv.balanceDue > 0;
      if (_invoiceFilter == 'paid') return inv.balanceDue <= 0;
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.obsidianMetalCard(primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'MONTHLY NET SUMMARY',
                        style: TextStyle(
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
              Tab(text: 'Rent Ledger (${ctrl.invoices.length})'),
              Tab(text: 'Expenses (${ctrl.staffExpenses.length + ctrl.cashEntries.where((e) => e.entryType == 'expense').length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // TAB 1: Rent Invoices & PDF Receipts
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
                                                    paymentMode: 'UPI / Cash',
                                                    utrNumber: '',
                                                    status: isPaid ? 'PAID' : 'DUE',
                                                  );
                                                },
                                                icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
                                                label: const Text('PDF Receipt', style: TextStyle(fontSize: 12)),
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
                                                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: AppTheme.success),
                                                  label: const Text('Remind', style: TextStyle(fontSize: 12, color: AppTheme.success)),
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
                    ),
                  ],
                ),

                // TAB 2: Owner Staff Payroll + Caretaker Petty Cash Expenses
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (ctrl.staffExpenses.isEmpty && pettyCashExp == 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text('No expenses recorded yet.', style: TextStyle(color: AppTheme.textSecondary)),
                        ),
                      ),
                    ...ctrl.staffExpenses.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              title: Text(
                                '${e.staffOrVendorName} · ${inrFormat.format(e.amount)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                '${ctrl.propertyName(e.propertyId)} · ${e.category} (${e.paymentMode.toUpperCase()})',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                              trailing: e.receiptUrl.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.receipt_long_rounded),
                                      onPressed: () => showImagePreviewDialog(context, e.receiptUrl, e.staffOrVendorName),
                                    )
                                  : null,
                            ),
                          ),
                        )),
                    ...ctrl.cashEntries.where((e) => e.entryType == 'expense').map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              title: Text(
                                'Caretaker Expense · ${inrFormat.format(e.amount)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                '${ctrl.propertyName(e.propertyId)} · ${e.description}',
                                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                              trailing: e.receiptUrl.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.receipt_long_rounded),
                                      onPressed: () => showImagePreviewDialog(context, e.receiptUrl, 'Caretaker Receipt'),
                                    )
                                  : null,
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
