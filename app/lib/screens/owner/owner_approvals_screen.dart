import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerApprovalsScreen extends StatelessWidget {
  final AppController ctrl;
  const OwnerApprovalsScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final pendingPays = ctrl.payments.where((p) => p.status == 'pending_verification').toList();
    final pendingMeters = ctrl.meterReadings.where((m) => m.status == 'pending_owner').toList();
    final pendingSettlements = ctrl.settlements.where((s) => s.status == 'pending_owner').toList();
    final pendingTransfers = ctrl.roomTransfers.where((t) => t.status == 'pending').toList();

    final totalTriage =
        pendingPays.length + pendingMeters.length + pendingSettlements.length + pendingTransfers.length;

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          // Top Flagship 1-Thumb Triage Card Deck (shows top actionable card across queues)
          if (totalTriage > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: _buildTopTriageCard(
                context,
                totalTriage: totalTriage,
                topPay: pendingPays.isNotEmpty ? pendingPays.first : null,
                topMeter: pendingMeters.isNotEmpty ? pendingMeters.first : null,
                topSettlement: pendingSettlements.isNotEmpty ? pendingSettlements.first : null,
                topTransfer: pendingTransfers.isNotEmpty ? pendingTransfers.first : null,
              ),
            ),
          TabBar(
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            tabs: [
              Tab(text: '${ctrl.t('utr_queue')} (${pendingPays.length})'),
              Tab(text: '${ctrl.t('meter_queue')} (${pendingMeters.length})'),
              Tab(text: '${ctrl.t('cash_handover')} (${pendingSettlements.length + pendingTransfers.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // 1. UTR Queue
                pendingPays.isEmpty
                    ? const Center(child: Text('All UPI UTR payments verified ✓'))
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
                                            fontWeight: FontWeight.w900,
                                            fontFeatures: [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                        StatusPill(text: ctrl.t('pending_verify'), color: AppTheme.warning),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${ten?.tenantName ?? 'Tenant'} · ${ctrl.propertyName(p.propertyId)} · UTR: ${p.utrNumber}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        if (p.proofUrl.isNotEmpty)
                                          TextButton.icon(
                                            onPressed: () => showImagePreviewDialog(context, p.proofUrl, 'Payment Proof'),
                                            icon: const Icon(Icons.image_rounded, size: 16),
                                            label: const Text('Proof'),
                                          ),
                                        const Spacer(),
                                        TextButton(
                                          onPressed: () => ctrl.verifyPayment(p.id, false),
                                          child: Text(ctrl.t('flag_issue'), style: const TextStyle(color: AppTheme.danger)),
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
                                          label: Text(ctrl.t('confirm_receipt')),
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
                    ? const Center(child: Text('All sub-meter readings published ✓'))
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
                                        Text('${ctrl.propertyName(m.propertyId)} · ${ctrl.roomLabel(m.roomId)}',
                                            style: const TextStyle(fontWeight: FontWeight.w900)),
                                        StatusPill(text: m.readingType, color: ctrl.brand.primaryColor),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${m.previousReading.toStringAsFixed(0)} → ${m.currentReading.toStringAsFixed(0)} kWh = ${m.units.toStringAsFixed(0)} units × ₹${m.ratePerUnit.toStringAsFixed(0)} = ${inrFormat.format(m.totalAmount)}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    Text(
                                      '${ctrl.t('occupied_split')} (${m.occupiedCount}): ${inrFormat.format(m.perTenantShare)} / tenant',
                                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.success),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        if (m.photoUrl.isNotEmpty)
                                          TextButton.icon(
                                            onPressed: () => showImagePreviewDialog(context, m.photoUrl, 'Meter Photo'),
                                            icon: const Icon(Icons.photo_camera_rounded, size: 16),
                                            label: const Text('Meter Photo'),
                                          ),
                                        const Spacer(),
                                        FilledButton(
                                          onPressed: () async {
                                            await ctrl.publishMeterReading(m.id);
                                            if (context.mounted) showSnack(context, 'Bill published to tenants!');
                                          },
                                          child: Text(ctrl.t('publish_bill')),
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
                    ...ctrl.properties.map((p) {
                      final cash = ctrl.cashInHandForProperty(p.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: ListTile(
                            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text('${ctrl.t('cash_in_hand')}: ${inrFormat.format(cash)}'),
                            trailing: cash > 0
                                ? FilledButton(
                                    onPressed: () async {
                                      await ctrl.markHandoverReceived(p.id, cash);
                                      if (context.mounted) showSnack(context, 'Handover recorded!');
                                    },
                                    child: Text(ctrl.t('mark_handover_received')),
                                  )
                                : const StatusPill(text: 'Settled ✓', color: AppTheme.success),
                          ),
                        ),
                      );
                    }),
                    if (pendingTransfers.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(ctrl.t('room_transfer'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      const SizedBox(height: 8),
                      ...pendingTransfers.map((tr) {
                        final ten = ctrl.tenancyById(tr.tenancyId);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              title: Text('${ten?.tenantName ?? 'Tenant'}: ${ctrl.bedLabelById(tr.fromBedId)} → ${ctrl.bedLabelById(tr.toBedId)}',
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text('New Rent: ${inrFormat.format(tr.newMonthlyRent)} · Meter Snap: ${tr.meterSnapshot.toStringAsFixed(0)} kWh'),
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
                      Text(ctrl.t('deposit_settlement'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      const SizedBox(height: 8),
                      ...pendingSettlements.map((s) {
                        final ten = ctrl.tenancyById(s.tenancyId);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              title: Text('${ten?.tenantName ?? 'Tenant'} · Net Refund ${inrFormat.format(s.netRefund)}',
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text(
                                'Deposit ${inrFormat.format(s.depositHeld)} − Rent ${inrFormat.format(s.finalRentDue)} − Elec ${inrFormat.format(s.finalElectricityDue)} − Ded ${inrFormat.format(s.deductions)}',
                              ),
                              trailing: FilledButton(
                                onPressed: () => ctrl.finalizeDepositSettlement(s.id, refundUtr: 'REFUND-VERIFIED'),
                                child: const Text('Release & Free Bed'),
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

  Widget _buildTopTriageCard(
    BuildContext context, {
    required int totalTriage,
    dynamic topPay,
    dynamic topMeter,
    dynamic topSettlement,
    dynamic topTransfer,
  }) {
    String badge = '1-THUMB TRIAGE DECK · $totalTriage PENDING';
    String title = '';
    String amount = '';
    String sub = '';
    VoidCallback? onApprove;

    if (topPay != null) {
      final ten = ctrl.tenancyById(topPay.tenancyId);
      badge = 'UPI UTR VERIFY · 1 OF $totalTriage';
      title = '${ten?.tenantName ?? 'Tenant'} · UTR ${topPay.utrNumber}';
      amount = inrFormat.format(topPay.amount);
      sub = ctrl.propertyName(topPay.propertyId);
      onApprove = () => ctrl.verifyPayment(topPay.id, true);
    } else if (topMeter != null) {
      badge = 'SUB-METER PUBLISH · 1 OF $totalTriage';
      title = '${ctrl.propertyName(topMeter.propertyId)} · ${ctrl.roomLabel(topMeter.roomId)}';
      amount = '${inrFormat.format(topMeter.perTenantShare)} / bed';
      sub = '${topMeter.units.toStringAsFixed(0)} kWh ÷ ${topMeter.occupiedCount} occupied';
      onApprove = () => ctrl.publishMeterReading(topMeter.id);
    } else if (topSettlement != null) {
      final ten = ctrl.tenancyById(topSettlement.tenancyId);
      badge = 'DEPOSIT SETTLEMENT · 1 OF $totalTriage';
      title = '${ten?.tenantName ?? 'Tenant'} Checkout';
      amount = '${inrFormat.format(topSettlement.netRefund)} Refund';
      sub = 'Deposit ${inrFormat.format(topSettlement.depositHeld)} − Deductions ${inrFormat.format(topSettlement.deductions)}';
      onApprove = () => ctrl.finalizeDepositSettlement(topSettlement.id, refundUtr: 'VERIFIED');
    } else if (topTransfer != null) {
      final ten = ctrl.tenancyById(topTransfer.tenancyId);
      badge = 'ROOM TRANSFER · 1 OF $totalTriage';
      title = '${ten?.tenantName ?? 'Tenant'} → ${ctrl.bedLabelById(topTransfer.toBedId)}';
      amount = inrFormat.format(topTransfer.newMonthlyRent);
      sub = 'Meter snapshot: ${topTransfer.meterSnapshot.toStringAsFixed(0)} kWh';
      onApprove = () => ctrl.approveRoomTransfer(topTransfer.id);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.obsidianMetalCard(ctrl.brand.primaryColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                badge,
                style: TextStyle(
                  color: ctrl.brand.primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
              const Text('PENDING REVIEW', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                    Text(sub,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                amount,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ctrl.brand.primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: ctrl.busy ? null : onApprove,
              icon: const Icon(Icons.check_circle_rounded, size: 17),
              label: const Text('✓ Approve & Snap Next Card →'),
            ),
          ),
        ],
      ),
    );
  }
}
