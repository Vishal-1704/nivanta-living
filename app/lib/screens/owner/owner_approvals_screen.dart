import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerApprovalsScreen extends StatelessWidget {
  final AppController ctrl;
  const OwnerApprovalsScreen({super.key, required this.ctrl});

  void _openFinalizeSettlementDialog(BuildContext context, String settlementId, String tenantName, double netRefund) {
    final utrCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Confirm Refund · $tenantName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Net refund payable: ${inrFormat.format(netRefund)}',
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: utrCtrl,
              decoration: const InputDecoration(
                labelText: 'Refund UTR / Cash Note',
                hintText: 'e.g. UPI-430912345678 or Cash Paid',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final ref = utrCtrl.text.trim().isEmpty ? 'SETTLED-BY-OWNER' : utrCtrl.text.trim();
              Navigator.pop(ctx);
              await ctrl.finalizeDepositSettlement(settlementId, refundUtr: ref);
              if (context.mounted) showSnack(context, 'Deposit settled & bed marked Vacant!');
            },
            child: const Text('Release & Free Bed'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingPays = ctrl.payments.where((p) => p.status == 'pending_verification').toList();
    final pendingMeters = ctrl.meterReadings.where((m) => m.status == 'pending_owner').toList();
    final pendingSettlements = ctrl.settlements.where((s) => s.status == 'pending_owner').toList();
    final pendingTransfers = ctrl.roomTransfers.where((t) => t.status == 'pending').toList();

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12.5),
            tabs: [
              Tab(text: 'UPI (${pendingPays.length})'),
              Tab(text: 'Meters (${pendingMeters.length})'),
              Tab(text: 'Cash & Exits (${pendingSettlements.length + pendingTransfers.length})'),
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
                                      'UTR: ${p.utrNumber}',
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
                                          onPressed: () => ctrl.verifyPayment(p.id, false),
                                          child: const Text('Flag Issue', style: TextStyle(color: AppTheme.danger)),
                                        ),
                                        const SizedBox(width: 8),
                                        FilledButton.icon(
                                          onPressed: () async {
                                            await ctrl.verifyPayment(p.id, true);
                                            if (context.mounted) {
                                              showSnack(context, 'Payment verified & receipt generated!');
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
                                            label: const Text('View Photo'),
                                          ),
                                        const Spacer(),
                                        FilledButton(
                                          onPressed: () async {
                                            await ctrl.publishMeterReading(m.id);
                                            if (context.mounted) showSnack(context, 'Electricity bill published!');
                                          },
                                          child: const Text('Approve & Publish'),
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
                            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Text('Cash held: ${inrFormat.format(cash)}', style: const TextStyle(fontSize: 12)),
                            trailing: cash > 0
                                ? FilledButton(
                                    onPressed: () async {
                                      await ctrl.markHandoverReceived(p.id, cash);
                                      if (context.mounted) showSnack(context, 'Cash handover confirmed!');
                                    },
                                    child: const Text('Got Cash ✓'),
                                  )
                                : const StatusPill(text: 'Settled ✓', color: AppTheme.success),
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
