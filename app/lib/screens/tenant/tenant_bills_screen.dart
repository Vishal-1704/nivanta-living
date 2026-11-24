import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class TenantBillsScreen extends StatelessWidget {
  final AppController ctrl;
  const TenantBillsScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Text('Sub-Meter Readings & Photo Proof', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        if (ctrl.meterReadings.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No published meter bills yet.'))),
        ...ctrl.meterReadings.map((m) => Padding(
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
                          Text('${ctrl.roomLabel(m.roomId)} · ${m.billingMonth}',
                              style: const TextStyle(fontWeight: FontWeight.w900)),
                          Text(
                            inrFormat.format(m.perTenantShare),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppTheme.success,
                              fontSize: 17,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${m.previousReading.toStringAsFixed(0)} → ${m.currentReading.toStringAsFixed(0)} kWh (${m.units.toStringAsFixed(0)} units × ₹${m.ratePerUnit.toStringAsFixed(0)} = ${inrFormat.format(m.totalAmount)}) ÷ ${m.occupiedCount} occupied beds',
                        style: const TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w600),
                      ),
                      if (m.photoUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => showImagePreviewDialog(context, m.photoUrl, 'Sub-Meter Photo Proof'),
                          icon: const Icon(Icons.photo_camera_rounded, size: 16),
                          label: const Text('View Timestamped Meter Photo ↗'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )),
        const SizedBox(height: 16),
        const Text('Verified Digital Receipts & UTRs', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        ...ctrl.payments.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(
                    '${inrFormat.format(p.amount)} · UTR ${p.utrNumber}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${p.mode.toUpperCase()}${p.receiptNo.isNotEmpty ? " · Receipt #${p.receiptNo}" : ""}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StatusPill(
                        text: p.status,
                        color: p.status == 'verified'
                            ? AppTheme.success
                            : (p.status == 'flagged' ? AppTheme.danger : AppTheme.warning),
                      ),
                      if (p.status == 'verified')
                        IconButton(
                          tooltip: ctrl.t('share_whatsapp'),
                          icon: const Icon(Icons.share_rounded, size: 18, color: AppTheme.success),
                          onPressed: () {
                            ctrl.shareOnWhatsApp(
                              phone: ctrl.userPhone,
                              message:
                                  '${ctrl.brand.appName} Verified Digital Receipt #${p.receiptNo}: Paid ${inrFormat.format(p.amount)} via UPI UTR ${p.utrNumber}.',
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            )),
      ],
    );
  }
}
