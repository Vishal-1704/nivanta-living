import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class CaretakerCashScreen extends StatefulWidget {
  final AppController ctrl;
  const CaretakerCashScreen({super.key, required this.ctrl});

  @override
  State<CaretakerCashScreen> createState() => _CaretakerCashScreenState();
}

class _CaretakerCashScreenState extends State<CaretakerCashScreen> {
  void _openAddCashModal(String entryType) {
    final c = widget.ctrl;
    if (c.properties.isEmpty) return;
    String propId = c.assignedPropertyId ?? c.properties.first.id;
    String category = entryType == 'cash_collected' ? 'rent_cash' : 'plumbing';
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    Uint8List? receiptBytes;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(
            entryType == 'cash_collected' ? 'Record Cash Rent' : 'Record Petty Cash Expense',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: propId,
                  isExpanded: true,
                  items: c.properties
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setS(() => propId = v!),
                  decoration: const InputDecoration(labelText: 'Property'),
                ),
                const SizedBox(height: 8),
                if (entryType == 'expense') ...[
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'plumbing', child: Text('Plumbing / Repair')),
                      DropdownMenuItem(value: 'groceries', child: Text('Groceries / Kitchen')),
                      DropdownMenuItem(value: 'cleaning', child: Text('Cleaning / Housekeeping')),
                      DropdownMenuItem(value: 'wifi_utility', child: Text('Wi-Fi / Utilities')),
                    ],
                    onChanged: (v) => setS(() => category = v!),
                    decoration: const InputDecoration(labelText: 'Category'),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Tenant / Room / Note'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final b = await pickAndCompressPhoto(ctx, title: 'Attach Receipt Photo');
                    if (b != null) setS(() => receiptBytes = b);
                  },
                  icon: Icon(receiptBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                  label: Text(receiptBytes != null ? 'Receipt Attached ✓' : 'Take Receipt Photo'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text);
                if (amt == null || amt <= 0) return;
                Navigator.pop(ctx);
                try {
                  await c.addCashLedgerEntry(
                    propertyId: propId,
                    entryType: entryType,
                    category: category,
                    amount: amt,
                    description: descCtrl.text,
                    receiptBytes: receiptBytes,
                  );
                  if (mounted) showSnack(context, 'Entry recorded!');
                } catch (e) {
                  if (mounted) showSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final cashInHand = c.cashInHandForProperty(c.assignedPropertyId);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KpiCard(
          label: 'Cash Held with You',
          value: inrFormat.format(cashInHand),
          color: c.brand.primaryColor,
          icon: Icons.account_balance_wallet_rounded,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _openAddCashModal('cash_collected'),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Cash Rent', maxLines: 1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openAddCashModal('expense'),
                icon: const Icon(Icons.receipt_outlined, size: 17),
                label: const Text('Add Expense', maxLines: 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...c.cashEntries.map((e) {
          final isExpense = e.entryType == 'expense';
          final isHandover = e.entryType == 'handover';
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (isExpense ? AppTheme.danger : AppTheme.success).withValues(alpha: 0.12),
                  child: Icon(
                    isHandover ? Icons.verified_rounded : (isExpense ? Icons.remove_rounded : Icons.add_rounded),
                    color: isExpense ? AppTheme.danger : AppTheme.success,
                  ),
                ),
                title: Text(
                  '${e.entryType.toUpperCase()} · ${inrFormat.format(e.amount)}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text('${c.propertyName(e.propertyId)} · ${e.description}', style: const TextStyle(fontSize: 12)),
                trailing: e.receiptUrl.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.image_outlined),
                        onPressed: () => showImagePreviewDialog(context, e.receiptUrl, 'Receipt Proof'),
                      )
                    : null,
              ),
            ),
          );
        }),
      ],
    );
  }
}
