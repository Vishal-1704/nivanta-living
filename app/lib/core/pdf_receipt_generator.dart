import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfReceiptGenerator {
  static final _inr = NumberFormat.currency(locale: 'en_IN', symbol: 'INR ', decimalDigits: 0);

  /// Generates and opens the native print/share dialog for an itemized PG rent receipt.
  static Future<void> shareRentReceipt({
    required String pgBrandName,
    required String propertyName,
    required String tenantName,
    required String tenantPhone,
    required String roomAndBed,
    required String billingMonth,
    required double rentAmount,
    required double electricityAmount,
    required double totalPaid,
    required String receiptNo,
    required String paymentMode,
    required String utrNumber,
    required String status,
  }) async {
    final doc = pw.Document();
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final cleanReceipt = receiptNo.isNotEmpty ? receiptNo : 'INV-${billingMonth.replaceAll(' ', '')}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        pgBrandName.toUpperCase(),
                        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(propertyName, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        status.toUpperCase() == 'PAID' || status.toUpperCase() == 'VERIFIED'
                            ? 'OFFICIAL RENT RECEIPT'
                            : 'RENT STATEMENT',
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo700),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text('Receipt #: $cleanReceipt', style: const pw.TextStyle(fontSize: 10)),
                      pw.Text('Date: $nowStr', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Tenant Details
            pw.Text('RESIDENT DETAILS', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey600)),
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300), borderRadius: pw.BorderRadius.circular(6)),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Name: $tenantName', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                      pw.SizedBox(height: 3),
                      pw.Text('Phone: $tenantPhone', style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Accommodation: $roomAndBed', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                      pw.SizedBox(height: 3),
                      pw.Text('Billing Period: $billingMonth', style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Itemized Table
            pw.Text('ITEMIZED BREAKDOWN', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey600)),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Particulars', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Amount', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
                  ],
                ),
                pw.TableRow(
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Monthly Room Rent ($billingMonth)', style: const pw.TextStyle(fontSize: 11))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(_inr.format(rentAmount), textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 11))),
                  ],
                ),
                if (electricityAmount > 0)
                  pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Electricity Sub-Meter Share (Split Equally)', style: const pw.TextStyle(fontSize: 11))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(_inr.format(electricityAmount), textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 11))),
                    ],
                  ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Total Amount ($status)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(_inr.format(totalPaid > 0 ? totalPaid : rentAmount + electricityAmount), textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 18),

            // Payment Reference
            pw.Text(
              'Payment Mode: ${paymentMode.toUpperCase()}${utrNumber.isNotEmpty ? "   |   UTR / Ref: $utrNumber" : ""}',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.Text(
              'Computer-generated digital receipt via $pgBrandName · Powered by Nivanta Living',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
    );

    final pdfBytes = await doc.save();
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: '${cleanReceipt}_${tenantName.replaceAll(' ', '_')}.pdf',
    );
  }
}
