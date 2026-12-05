import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/models.dart';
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
  static const _expenseCategories = [
    ('plumbing', 'Plumbing / Repair'),
    ('groceries', 'Groceries / Kitchen'),
    ('cleaning', 'Housekeeping'),
    ('wifi_utility', 'Wi-Fi / Utilities'),
  ];

  void _openAddCashModal(String entryType) {
    final c = widget.ctrl;
    if (c.properties.isEmpty) return;
    String propId = c.activeCarePropertyId ?? c.properties.first.id;
    String category = entryType == 'cash_collected' ? 'rent_cash' : 'plumbing';
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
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
                  Text(
                    entryType == 'cash_collected' ? 'Record Cash Rent' : 'Record Petty Cash Expense',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  if (c.activeCarePropertyId != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Property: ${c.propertyName(c.activeCarePropertyId)}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (c.activeCarePropertyId == null && c.properties.length > 1) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: c.properties
                          .map((p) => ChoiceChip(
                                label: Text(p.name, style: const TextStyle(fontSize: 12)),
                                selected: propId == p.id,
                                onSelected: (_) => setS(() => propId = p.id),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (entryType == 'expense') ...[
                    const Text('Category',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _expenseCategories
                          .map((cat) => ChoiceChip(
                                label: Text(cat.$2, style: const TextStyle(fontSize: 12)),
                                selected: category == cat.$1,
                                onSelected: (_) => setS(() => category = cat.$1),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Amount (₹)', hintText: 'e.g. 500'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: entryType == 'cash_collected' ? 'Tenant / Room / Month Note' : 'Expense Description',
                      hintText: entryType == 'cash_collected' ? 'e.g. Rm 201 Rahul May Cash' : 'e.g. Sink tap washer Room 204',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final b = await pickAndCompressPhoto(ctx, title: 'Attach Receipt Photo');
                      if (b != null) setS(() => receiptBytes = b);
                    },
                    icon: Icon(receiptBytes != null ? Icons.check_circle : Icons.camera_alt_outlined),
                    label: Text(
                      receiptBytes != null
                          ? 'Receipt Attached (${(receiptBytes!.length / 1024).toStringAsFixed(0)} KB)'
                          : 'Take / Upload Receipt Photo',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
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
                          child: const Text('Save Entry'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openCashDetailSheet(PgCashEntry e) {
    final c = widget.ctrl;
    final isExpense = e.entryType == 'expense';
    final isHandover = e.entryType == 'handover';
    final label = isHandover ? 'Owner Cash Handover' : (isExpense ? 'Petty Cash Expense' : 'Cash Rent Collected');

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
                  Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  StatusPill(
                    text: e.handoverStatus.toUpperCase(),
                    color: e.handoverStatus == 'received' ? AppTheme.success : AppTheme.warning,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                inrFormat.format(e.amount),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: isExpense ? AppTheme.danger : AppTheme.success,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              _detailRow('Property', c.propertyName(e.propertyId)),
              _detailRow('Category', e.category.replaceAll('_', ' ').toUpperCase()),
              _detailRow('Logged On', DateFormat('dd MMM yyyy, hh:mm a').format(e.createdAt.toLocal())),
              _detailRow('Description', e.description.isEmpty ? '-' : e.description),
              if (e.receiptUrl.isNotEmpty) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showImagePreviewDialog(context, e.receiptUrl, label);
                  },
                  icon: const Icon(Icons.image_outlined, size: 17),
                  label: const Text('View Attached Receipt Photo'),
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
            width: 96,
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
    final c = widget.ctrl;
    final activePropId = c.activeCarePropertyId;
    final cashInHand = c.cashInHandForProperty(activePropId);
    final entries = activePropId == null
        ? c.cashEntries
        : c.cashEntries.where((e) => e.propertyId == activePropId).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KpiCard(
          label: cashInHand < 0 ? 'Owner Owes You' : 'Cash Held with You',
          value: cashInHand == 0 ? '₹0' : inrFormat.format(cashInHand.abs()),
          color: cashInHand < 0 ? AppTheme.danger : c.brand.primaryColor,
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
        if (entries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text('No cash or expense entries yet.', style: TextStyle(color: AppTheme.textSecondary)),
            ),
          ),
        ...entries.map((e) {
          final isExpense = e.entryType == 'expense';
          final isHandover = e.entryType == 'handover';
          final label = isHandover ? 'HANDOVER' : (isExpense ? 'EXPENSE' : 'CASH RENT');
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                onTap: () => _openCashDetailSheet(e),
                leading: CircleAvatar(
                  backgroundColor: (isExpense ? AppTheme.danger : AppTheme.success).withValues(alpha: 0.12),
                  child: Icon(
                    isHandover ? Icons.verified_rounded : (isExpense ? Icons.remove_rounded : Icons.add_rounded),
                    color: isExpense ? AppTheme.danger : AppTheme.success,
                  ),
                ),
                title: Text(
                  '$label · ${inrFormat.format(e.amount)}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  '${e.category.replaceAll('_', ' ')} · ${e.description.isEmpty ? c.propertyName(e.propertyId) : e.description}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Icon(
                  e.receiptUrl.isNotEmpty ? Icons.receipt_long_rounded : Icons.chevron_right_rounded,
                  size: 19,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
