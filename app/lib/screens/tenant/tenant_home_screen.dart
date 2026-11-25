import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/photo_helper.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class TenantHomeScreen extends StatelessWidget {
  final AppController ctrl;
  const TenantHomeScreen({super.key, required this.ctrl});

  void _openPayUtrSheet(BuildContext context, PgInvoice inv) {
    final utrCtrl = TextEditingController();
    final amtCtrl = TextEditingController(text: inv.balanceDue.toStringAsFixed(0));
    Uint8List? proofBytes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ctrl.t('pay_upi_utr'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.stoneCanvas,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.warmBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pay directly to Owner UPI ID (Zero Gateway Fee):',
                          style: TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              ctrl.org?.ownerUpiId.isNotEmpty == true ? ctrl.org!.ownerUpiId : 'Ask PG Owner for UPI ID',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            ),
                          ),
                          if (ctrl.org?.ownerUpiQrUrl.isNotEmpty == true)
                            TextButton.icon(
                              onPressed: () => showImagePreviewDialog(context, ctrl.org!.ownerUpiQrUrl, 'Owner UPI QR'),
                              icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                              label: const Text('View QR'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount Paid (₹ — Full or Partial)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: utrCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: ctrl.t('utr_12_digit')),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final b = await pickAndCompressPhoto(ctx, title: 'Attach Payment Screenshot');
                    if (b != null) setS(() => proofBytes = b);
                  },
                  icon: Icon(proofBytes != null ? Icons.check_circle : Icons.image_rounded),
                  label: Text(
                    proofBytes != null
                        ? '${ctrl.t('photo_attached')} (${(proofBytes!.length / 1024).toStringAsFixed(0)} KB)'
                        : 'Attach Payment Screenshot (Optional)',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (utrCtrl.text.trim().length < 6) return;
                    Navigator.pop(ctx);
                    try {
                      await ctrl.submitUtrPayment(
                        invoice: inv,
                        utrNumber: utrCtrl.text,
                        customAmount: double.tryParse(amtCtrl.text),
                        proofBytes: proofBytes,
                      );
                      if (context.mounted) showSnack(context, 'UTR submitted for Owner verification!');
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString(), isError: true);
                    }
                  },
                  child: Text('${ctrl.t('submit_utr')} →'),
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
    final ten = ctrl.myTenancy;
    final latestInv = ctrl.invoices.isNotEmpty ? ctrl.invoices.first : null;
    final latestMeter = ctrl.meterReadings.isNotEmpty ? ctrl.meterReadings.first : null;
    final roommates = ten != null ? ctrl.activeTenanciesForRoom(ten.roomId) : <PgTenancy>[];

    return RefreshIndicator(
      onRefresh: ctrl.loadWorkspace,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Flagship Perforated "Resident Living Pass" Card
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Half: Daylight Enterprise Boarding Header
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.obsidianMetalCard(ctrl.brand.primaryColor).copyWith(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              ten != null
                                  ? '${ctrl.propertyName(ten.propertyId).toUpperCase()} · ${ten.billingCycle == "first_to_first" ? "1ST–1ST" : "JOIN CYCLE"}'
                                  : ctrl.brand.appName.toUpperCase(),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          if (ten != null) ...[
                            const SizedBox(width: 8),
                            StatusPill(
                              text: 'DEPOSIT ${inrFormat.format(ten.securityDeposit)} SAFE',
                              color: AppTheme.success,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ten?.tenantName ?? ctrl.userFullName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ten != null ? ctrl.bedLabelById(ten.bedId) : 'RESIDENT PASS',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (latestInv != null) ...[
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${latestInv.billingMonth} Due',
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  inrFormat.format(latestInv.balanceDue),
                                  style: TextStyle(
                                    color: latestInv.status == 'paid' ? AppTheme.success : ctrl.brand.primaryColor,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Perforated Ticket Divider
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppTheme.stoneCanvas,
                          borderRadius: BorderRadius.horizontal(right: Radius.circular(14)),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (_, c) => Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(
                              (c.maxWidth / 12).floor(),
                              (_) => Container(width: 5, height: 1.5, color: AppTheme.warmBorder),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 14,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppTheme.stoneCanvas,
                          borderRadius: BorderRadius.horizontal(left: Radius.circular(14)),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom Half: Roommate Electricity Split Bar & Direct UPI Action
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (latestInv != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Rent ${inrFormat.format(latestInv.rentAmount)} + Sub-Meter ${inrFormat.format(latestInv.electricityAmount)}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusPill(
                              text: latestInv.status == 'paid'
                                  ? ctrl.t('paid')
                                  : latestInv.status == 'pending_verification'
                                      ? ctrl.t('pending_verify')
                                      : ctrl.t('due'),
                              color: latestInv.status == 'paid'
                                  ? AppTheme.success
                                  : latestInv.status == 'pending_verification'
                                      ? AppTheme.warning
                                      : AppTheme.danger,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (latestMeter != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Sub-Meter Split (${latestMeter.units.toStringAsFixed(0)} kWh ÷ ${latestMeter.occupiedCount} Occupied)',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.muted),
                              ),
                            ),
                            if (latestMeter.photoUrl.isNotEmpty)
                              InkWell(
                                onTap: () => showImagePreviewDialog(context, latestMeter.photoUrl, 'Meter Photo Proof'),
                                child: const Text(
                                  'Photo Proof ↗',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.success),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: (roommates.isEmpty
                                  ? [ten]
                                  : roommates)
                              .whereType<PgTenancy>()
                              .map((rm) => Expanded(
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 6),
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.stoneCanvas,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            rm.tenantName.split(' ').first,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.muted),
                                          ),
                                          Text(
                                            inrFormat.format(latestMeter.perTenantShare),
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              fontFeatures: [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (latestInv != null && latestInv.balanceDue > 0)
                        ElevatedButton.icon(
                          onPressed: () => _openPayUtrSheet(context, latestInv),
                          icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                          label: Text('${ctrl.t('pay_upi_utr')} (${inrFormat.format(latestInv.balanceDue)}) →'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text(ctrl.t('notices'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...ctrl.notices.map((n) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(Icons.campaign_rounded, color: ctrl.brand.primaryColor),
                    title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(n.body),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
