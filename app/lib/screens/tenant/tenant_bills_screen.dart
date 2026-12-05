import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/pdf_receipt_generator.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class TenantBillsScreen extends StatelessWidget {
  final AppController ctrl;
  const TenantBillsScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final ten = ctrl.myTenancy;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text(
          'Sub-Meter Readings & Photo Proof',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 8),
        if (ctrl.meterReadings.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No published meter bills yet.', style: TextStyle(color: AppTheme.textSecondary)),
            ),
          ),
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
                          Text(
                            '${ctrl.roomLabel(m.roomId)} · ${m.billingMonth}',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          Text(
                            inrFormat.format(m.perTenantShare),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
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
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      if (m.photoUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => showImagePreviewDialog(context, m.photoUrl, 'Sub-Meter Photo Proof'),
                          icon: const Icon(Icons.photo_camera_outlined, size: 16),
                          label: const Text('View Timestamped Meter Photo'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )),
        const SizedBox(height: 16),
        const Text(
          'Digital Receipts & Payments',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 8),
        if (ctrl.payments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No payment records yet.', style: TextStyle(color: AppTheme.textSecondary)),
            ),
          ),
        ...ctrl.payments.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(
                    '${inrFormat.format(p.amount)} · UTR ${p.utrNumber}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    '${p.mode.toUpperCase()}${p.receiptNo.isNotEmpty ? " · Receipt #${p.receiptNo}" : ""}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
                      if (p.status == 'verified') ...[
                        IconButton(
                          tooltip: 'Download PDF Receipt',
                          icon: const Icon(Icons.picture_as_pdf_outlined, size: 19, color: AppTheme.textPrimary),
                          onPressed: () {
                            final inv = ctrl.invoices.where((i) => i.id == p.invoiceId).firstOrNull;
                            PdfReceiptGenerator.shareRentReceipt(
                              pgBrandName: ctrl.brand.appName,
                              propertyName: ctrl.propertyName(p.propertyId),
                              tenantName: ten?.tenantName ?? ctrl.userFullName,
                              tenantPhone: ctrl.userPhone,
                              roomAndBed: ten != null ? ctrl.bedLabelById(ten.bedId) : '',
                              billingMonth: inv?.billingMonth ?? 'Rent Receipt',
                              rentAmount: inv?.rentAmount ?? ten?.monthlyRent ?? p.amount,
                              electricityAmount: inv?.electricityAmount ?? 0,
                              totalPaid: p.amount,
                              receiptNo: p.receiptNo,
                              paymentMode: p.mode,
                              utrNumber: p.utrNumber,
                              status: 'PAID',
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Share on WhatsApp',
                          icon: const WhatsAppIcon(size: 18, color: AppTheme.success),
                          onPressed: () {
                            ctrl.shareOnWhatsApp(
                              phone: ctrl.userPhone,
                              message:
                                  '${ctrl.brand.appName} Verified Digital Receipt #${p.receiptNo}: Paid ${inrFormat.format(p.amount)} via UPI UTR ${p.utrNumber}.',
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )),
      ],
    );
  }
}
