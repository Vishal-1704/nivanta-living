import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_controller.dart';
import '../../core/billing_math.dart';
import '../../core/models.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerApprovalsScreen extends StatelessWidget {
  final AppController ctrl;
  const OwnerApprovalsScreen({super.key, required this.ctrl});

  void _openFinalizeSettlementDialog(BuildContext context, String settlementId, String tenantName, double netRefund) {
    final noteCtrl = TextEditingController();
    String refundMode = 'UPI / GPay';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Confirm Refund · $tenantName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(
                  'Net refund payable: ${inrFormat.format(netRefund)}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.success),
                ),
                const SizedBox(height: 12),
                const Text('How did you refund the deposit?',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['UPI / GPay', 'Cash', 'Bank Transfer']
                      .map((m) => ChoiceChip(
                            label: Text(m, style: const TextStyle(fontSize: 12.5)),
                            selected: refundMode == m,
                            onSelected: (_) => setS(() => refundMode = m),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reference / Note (Optional)',
                    hintText: 'e.g. Paid via GPay or Cash handed over',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () async {
                          final note = noteCtrl.text.trim();
                          final ref = note.isEmpty ? refundMode : '$refundMode · $note';
                          Navigator.pop(ctx);
                          try {
                            await ctrl.finalizeDepositSettlement(settlementId, refundUtr: ref);
                            if (context.mounted) showSnack(context, 'Deposit settled & bed marked Vacant!');
                          } catch (e) {
                            if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                          }
                        },
                        child: const Text('Release & Free Bed'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badgedTab(String label, int count) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          if (count > 0) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: AppTheme.danger,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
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
            width: 112,
            child: Text(k, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
          ),
          Expanded(
            child: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
          ),
        ],
      ),
    );
  }

  void _openPaymentDetailSheet(BuildContext context, PgPayment p) {
    final ten = ctrl.tenancyById(p.tenancyId);
    final timeStr = DateFormat('dd MMM yyyy, hh:mm a').format(p.createdAt.toLocal());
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
                  const Text('UPI Payment Analysis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const StatusPill(text: 'Pending Check', color: AppTheme.warning),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                inrFormat.format(p.amount),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              _detailRow('Resident', ten?.tenantName ?? 'Tenant'),
              _detailRow('Phone', ten?.tenantPhone ?? '-'),
              _detailRow('Room / Bed', ten != null ? ctrl.bedLabelById(ten.bedId) : '-'),
              _detailRow('Property', ctrl.propertyName(p.propertyId)),
              _detailRow('UTR Reference', p.utrNumber),
              _detailRow('Submitted', timeStr),
              if (p.proofUrl.isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showImagePreviewDialog(context, p.proofUrl, 'Payment Proof');
                  },
                  icon: const Icon(Icons.image_outlined, size: 17),
                  label: const Text('Inspect Payment Screenshot'),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        try {
                          await ctrl.verifyPayment(p.id, false);
                        } catch (e) {
                          if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                        }
                      },
                      child: const Text('Flag Issue', style: TextStyle(color: AppTheme.danger)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        try {
                          await ctrl.verifyPayment(p.id, true);
                          if (context.mounted) showSnack(context, 'Payment verified & receipt generated!');
                        } catch (e) {
                          if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                        }
                      },
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text('Confirm Payment'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEditMeterSheet(BuildContext context, PgMeterReading m) {
    final readingCtrl = TextEditingController(text: m.currentReading.toStringAsFixed(1));
    final rateCtrl = TextEditingController(text: m.ratePerUnit.toStringAsFixed(0));
    Uint8List? newPhotoBytes;
    bool clearPhoto = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final curr = double.tryParse(readingCtrl.text);
          final rate = double.tryParse(rateCtrl.text);
          final valid = curr != null && curr >= m.previousReading && rate != null && rate > 0;
          final split = valid
              ? BillingMath.calculateElectricitySplit(
                  previousReading: m.previousReading,
                  currentReading: curr,
                  ratePerUnit: rate,
                  occupiedCount: m.occupiedCount,
                )
              : null;

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Correct Bill · ${ctrl.roomLabel(m.roomId)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      'Previous Locked: ${m.previousReading.toStringAsFixed(1)} kWh · Split across ${m.occupiedCount} occupied bed(s)',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: readingCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setS(() {}),
                            decoration: const InputDecoration(labelText: 'Current kWh'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: rateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setS(() {}),
                            decoration: const InputDecoration(labelText: 'Rate (₹/kWh)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final bytes = await pickAndCompressPhoto(ctx, title: 'Update Meter Photo (Optional)');
                              if (bytes != null && ctx.mounted) {
                                setS(() {
                                  newPhotoBytes = bytes;
                                  clearPhoto = false;
                                });
                              }
                            },
                            icon: const Icon(Icons.camera_alt_outlined, size: 17),
                            label: Text(
                              newPhotoBytes != null
                                  ? 'New Photo Selected ✓'
                                  : (m.photoUrl.isNotEmpty && !clearPhoto
                                      ? 'Replace Photo (Optional)'
                                      : 'Add Photo (Optional)'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if ((m.photoUrl.isNotEmpty || newPhotoBytes != null) && !clearPhoto) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => setS(() {
                              newPhotoBytes = null;
                              clearPhoto = true;
                            }),
                            child: const Text('Remove', style: TextStyle(color: AppTheme.danger)),
                          ),
                        ],
                      ],
                    ),
                    if (split != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.successBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.successBorder),
                        ),
                        child: Text(
                          '${split.units.toStringAsFixed(1)} units = ${inrFormat.format(split.totalAmount)} · ${inrFormat.format(split.perTenantShare)} / resident',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.success),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Enter a valid reading (>= previous kWh) and positive rate.',
                        style: TextStyle(fontSize: 12, color: AppTheme.danger),
                      ),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: !valid
                          ? null
                          : () async {
                              Navigator.pop(ctx);
                              try {
                                await ctrl.updatePendingMeterReading(
                                  reading: m,
                                  currentReading: curr,
                                  ratePerUnit: rate,
                                  photoBytes: newPhotoBytes,
                                  clearPhoto: clearPhoto,
                                );
                                if (context.mounted) showSnack(context, 'Meter reading & bill updated!');
                              } catch (e) {
                                if (context.mounted) {
                                  showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                                }
                              }
                            },
                      child: const Text('Save Corrected Reading'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openMeterDetailSheet(BuildContext context, PgMeterReading m) {
    final occupants = ctrl.activeTenanciesForRoom(m.roomId);
    final timeStr = DateFormat('dd MMM yyyy, hh:mm a').format(m.createdAt.toLocal());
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
                      'Meter Check · ${ctrl.roomLabel(m.roomId)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                  StatusPill(text: m.readingType.toUpperCase(), color: ctrl.brand.primaryColor),
                ],
              ),
              const SizedBox(height: 12),
              _detailRow('Property', ctrl.propertyName(m.propertyId)),
              _detailRow('Billing Month', m.billingMonth),
              _detailRow('Previous kWh', m.previousReading.toStringAsFixed(1)),
              _detailRow('Current kWh', m.currentReading.toStringAsFixed(1)),
              _detailRow('Units Used', '${m.units.toStringAsFixed(1)} kWh × ₹${m.ratePerUnit.toStringAsFixed(0)}'),
              _detailRow('Room Total', inrFormat.format(m.totalAmount)),
              _detailRow('Active Occupants', '${m.occupiedCount} (${occupants.map((t) => t.tenantName).join(', ')})'),
              _detailRow('Per-Bed Share', '${inrFormat.format(m.perTenantShare)} / resident'),
              _detailRow('Snapped On', timeStr),
              if (m.autoPublishAt != null)
                _detailRow('Auto-Publish Window', DateFormat('hh:mm a').format(m.autoPublishAt!.toLocal())),
              if (m.photoUrl.isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showImagePreviewDialog(context, m.photoUrl, 'Meter Photo');
                  },
                  icon: const Icon(Icons.photo_camera_outlined, size: 17),
                  label: const Text('Inspect Sub-Meter Photo'),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openEditMeterSheet(context, m);
                },
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit Reading / Correct Bill'),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await ctrl.publishMeterReading(m.id);
                    if (context.mounted) showSnack(context, 'Electricity bill published!');
                  } catch (e) {
                    if (context.mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                  }
                },
                child: const Text('Approve & Add to Tenant Bills'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettlementDetailSheet(BuildContext context, PgSettlement s, String tName) {
    final ten = ctrl.tenancyById(s.tenancyId);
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
              Text('Checkout Settlement · $tName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text(
                '${ctrl.propertyName(s.propertyId)}${ten != null ? ' · ${ctrl.bedLabelById(ten.bedId)}' : ''}',
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              _detailRow('Deposit Held', inrFormat.format(s.depositHeld)),
              _detailRow('Final Rent Due', '− ${inrFormat.format(s.finalRentDue)}'),
              _detailRow('Final Electricity', '− ${inrFormat.format(s.finalElectricityDue)}'),
              _detailRow('Deductions', '− ${inrFormat.format(s.deductions)}'),
              _detailRow('Deduction Note', s.deductionReason.isEmpty ? 'None' : s.deductionReason),
              _detailRow('Net Refund', inrFormat.format(s.netRefund)),
              if (s.evidenceUrl.isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showImagePreviewDialog(context, s.evidenceUrl, 'Checkout Inspection Photo');
                  },
                  icon: const Icon(Icons.photo_outlined, size: 17),
                  label: const Text('View Inspection Evidence'),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openFinalizeSettlementDialog(context, s.id, tName, s.netRefund);
                },
                child: const Text('Enter Refund UTR & Free Bed'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCashCustodyDetailSheet(BuildContext context, PgProperty p, double cash) {
    final entries = ctrl.cashEntries.where((e) => e.propertyId == p.id).take(8).toList();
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
              Text('Cash Custody · ${p.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                cash < 0
                    ? 'Staff Owed (Reimburse): ${inrFormat.format(cash.abs())}'
                    : (cash > 0
                        ? 'Net Cash With Caretaker: ${inrFormat.format(cash)}'
                        : 'Cash Custody Settled: ₹0'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: cash < 0 ? AppTheme.danger : (cash > 0 ? AppTheme.textPrimary : AppTheme.success),
                ),
              ),
              const SizedBox(height: 12),
              if (entries.isEmpty)
                const Text('No cash entries logged for this property yet.', style: TextStyle(color: AppTheme.textSecondary))
              else
                ...entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${e.entryType.replaceAll('_', ' ').toUpperCase()}${e.description.isNotEmpty ? ' · ${e.description}' : ''}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          Text(
                            '${e.entryType == 'cash_collected' ? '+' : '−'}${inrFormat.format(e.amount)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: e.entryType == 'cash_collected' ? AppTheme.success : AppTheme.danger,
                            ),
                          ),
                        ],
                      ),
                    )),
              if (cash > 0) ...[
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await ctrl.markHandoverReceived(p.id, cash);
                    if (context.mounted) showSnack(context, 'Cash handover confirmed!');
                  },
                  child: const Text('Confirm Cash Received ✓'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingPays = ctrl.payments.where((p) => p.status == 'pending_verification').toList();
    final pendingMeters = ctrl.meterReadings.where((m) => m.status == 'pending_owner').toList();
    final pendingSettlements = ctrl.settlements.where((s) => s.status == 'pending_owner').toList();
    final pendingTransfers = ctrl.roomTransfers.where((t) => t.status == 'pending').toList();
    final cashPendingProps = ctrl.properties.where((p) => ctrl.cashInHandForProperty(p.id) > 0).length;
    final cashAndExitsCount = pendingSettlements.length + pendingTransfers.length + cashPendingProps;

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12.5),
            tabs: [
              _badgedTab('UPI', pendingPays.length),
              _badgedTab('Meters', pendingMeters.length),
              _badgedTab('Handover', cashAndExitsCount),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // 1. UPI UTR Queue
                pendingPays.isEmpty
                    ? const Center(
                        child: Text(
                          'All UPI payments verified ✓',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: pendingPays.length,
                        itemBuilder: (_, i) {
                          final p = pendingPays[i];
                          final ten = ctrl.tenancyById(p.tenancyId);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _openPaymentDetailSheet(context, p),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            inrFormat.format(p.amount),
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                          const StatusPill(text: 'Pending Check', color: AppTheme.warning),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${ten?.tenantName ?? 'Tenant'} · ${ctrl.propertyName(p.propertyId)}',
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                      ),
                                      Text(
                                        'UTR: ${p.utrNumber} · Tap to inspect details',
                                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          if (p.proofUrl.isNotEmpty)
                                            TextButton.icon(
                                              onPressed: () => showImagePreviewDialog(context, p.proofUrl, 'Payment Proof'),
                                              icon: const Icon(Icons.image_outlined, size: 16),
                                              label: const Text('Proof'),
                                            ),
                                          const Spacer(),
                                          TextButton(
                                            onPressed: () async {
                                              try {
                                                await ctrl.verifyPayment(p.id, false);
                                              } catch (e) {
                                                if (context.mounted) {
                                                  showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                                                }
                                              }
                                            },
                                            child: const Text('Flag Issue', style: TextStyle(color: AppTheme.danger)),
                                          ),
                                          const SizedBox(width: 8),
                                          FilledButton.icon(
                                            onPressed: () async {
                                              try {
                                                await ctrl.verifyPayment(p.id, true);
                                                if (context.mounted) {
                                                  showSnack(context, 'Payment verified & receipt generated!');
                                                }
                                              } catch (e) {
                                                if (context.mounted) {
                                                  showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                                                }
                                              }
                                            },
                                            icon: const Icon(Icons.check_rounded, size: 16),
                                            label: const Text('Confirm'),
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

                // 2. Meter Publish Queue
                pendingMeters.isEmpty
                    ? const Center(
                        child: Text(
                          'All sub-meter readings published ✓',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: pendingMeters.length,
                        itemBuilder: (_, i) {
                          final m = pendingMeters[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _openMeterDetailSheet(context, m),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${ctrl.propertyName(m.propertyId)} · ${ctrl.roomLabel(m.roomId)}',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          StatusPill(text: m.readingType, color: ctrl.brand.primaryColor),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${m.previousReading.toStringAsFixed(0)} → ${m.currentReading.toStringAsFixed(0)} kWh (${m.units.toStringAsFixed(0)} units × ₹${m.ratePerUnit.toStringAsFixed(0)} = ${inrFormat.format(m.totalAmount)})',
                                        style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Split (${m.occupiedCount} occupied): ${inrFormat.format(m.perTenantShare)} / tenant',
                                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.success),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          if (m.photoUrl.isNotEmpty)
                                            TextButton.icon(
                                              onPressed: () => showImagePreviewDialog(context, m.photoUrl, 'Meter Photo'),
                                              icon: const Icon(Icons.photo_camera_outlined, size: 16),
                                              label: const Text('Photo'),
                                            ),
                                          TextButton.icon(
                                            onPressed: () => _openEditMeterSheet(context, m),
                                            icon: const Icon(Icons.edit_outlined, size: 16),
                                            label: const Text('Edit'),
                                          ),
                                          const Spacer(),
                                          FilledButton(
                                            onPressed: () async {
                                              try {
                                                await ctrl.publishMeterReading(m.id);
                                                if (context.mounted) showSnack(context, 'Electricity bill published!');
                                              } catch (e) {
                                                if (context.mounted) {
                                                  showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
                                                }
                                              }
                                            },
                                            child: const Text('Approve & Publish'),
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

                // 3. Cash Handover, Room Transfers & Deposit Settlements
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Caretaker Cash-in-Hand',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    ...ctrl.properties.map((p) {
                      final cash = ctrl.cashInHandForProperty(p.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: ListTile(
                            onTap: () => _openCashCustodyDetailSheet(context, p, cash),
                            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Text(
                              cash < 0
                                  ? 'Staff owed: ${inrFormat.format(cash.abs())} · Tap for ledger'
                                  : (cash > 0
                                      ? 'Cash held: ${inrFormat.format(cash)} · Tap for ledger'
                                      : 'Settled ₹0 · Tap for ledger'),
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: cash > 0
                                ? FilledButton(
                                    onPressed: () async {
                                      await ctrl.markHandoverReceived(p.id, cash);
                                      if (context.mounted) showSnack(context, 'Cash handover confirmed!');
                                    },
                                    child: const Text('Got Cash ✓'),
                                  )
                                : (cash < 0
                                    ? const StatusPill(text: 'Staff Owed', color: AppTheme.danger)
                                    : const StatusPill(text: 'Settled ✓', color: AppTheme.success)),
                          ),
                        ),
                      );
                    }),
                    if (pendingTransfers.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Room / Bed Transfers',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      ...pendingTransfers.map((tr) {
                        final ten = ctrl.tenancyById(tr.tenancyId);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              onTap: () => showModalBottomSheet(
                                context: context,
                                backgroundColor: Colors.white,
                                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                                builder: (ctx) => SafeArea(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Text('Room Transfer · ${ten?.tenantName ?? 'Tenant'}',
                                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 10),
                                        _detailRow('Move From -> To', '${ctrl.bedLabelById(tr.fromBedId)} → ${ctrl.bedLabelById(tr.toBedId)}'),
                                        _detailRow('New Rent', inrFormat.format(tr.newMonthlyRent)),
                                        _detailRow('Meter Snap', '${tr.meterSnapshot.toStringAsFixed(0)} kWh'),
                                        _detailRow('Reason', tr.reason.isEmpty ? '-' : tr.reason),
                                        const SizedBox(height: 14),
                                        FilledButton(
                                          onPressed: () {
                                            Navigator.pop(ctx);
                                            ctrl.approveRoomTransfer(tr.id);
                                          },
                                          child: const Text('Approve Room Transfer'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              title: Text(
                                '${ten?.tenantName ?? 'Tenant'}: ${ctrl.bedLabelById(tr.fromBedId)} → ${ctrl.bedLabelById(tr.toBedId)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                              ),
                              subtitle: Text(
                                'New Rent: ${inrFormat.format(tr.newMonthlyRent)} · Meter Snap: ${tr.meterSnapshot.toStringAsFixed(0)} kWh',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: FilledButton(
                                onPressed: () => ctrl.approveRoomTransfer(tr.id),
                                child: const Text('Approve'),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                    if (pendingSettlements.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Checkout & Deposit Refunds',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      ...pendingSettlements.map((s) {
                        final ten = ctrl.tenancyById(s.tenancyId);
                        final tName = ten?.tenantName ?? 'Tenant';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              onTap: () => _openSettlementDetailSheet(context, s, tName),
                              title: Text(
                                '$tName · Refund ${inrFormat.format(s.netRefund)}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                'Deposit ${inrFormat.format(s.depositHeld)} − Rent ${inrFormat.format(s.finalRentDue)} − Elec ${inrFormat.format(s.finalElectricityDue)} − Ded ${inrFormat.format(s.deductions)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: FilledButton(
                                onPressed: () => _openFinalizeSettlementDialog(context, s.id, tName, s.netRefund),
                                child: const Text('Settle'),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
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
