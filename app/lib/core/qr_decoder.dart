import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

class DecodedQrResult {
  final String rawText;
  final String? upiId;
  final String? payeeName;

  const DecodedQrResult({
    required this.rawText,
    this.upiId,
    this.payeeName,
  });

  bool get isUpi => upiId != null && upiId!.isNotEmpty;
}

/// Decodes a QR code image locally on-device and extracts UPI VPA (`pa`) and Payee Name (`pn`).
DecodedQrResult? decodeQrFromBytes(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  // Cap huge images for snappy mobile decode while keeping sharp QR modules
  final target = (decoded.width > 900 || decoded.height > 900)
      ? img.copyResize(decoded, width: decoded.width >= decoded.height ? 900 : -1, height: decoded.height > decoded.width ? 900 : -1)
      : decoded;

  final rgbaBytes = target.convert(numChannels: 4).getBytes(order: img.ChannelOrder.abgr);
  final pixels = rgbaBytes.buffer.asInt32List();
  final reader = QRCodeReader();

  for (final useHybrid in [true, false]) {
    try {
      final source = RGBLuminanceSource(target.width, target.height, pixels);
      final binarizer = useHybrid ? HybridBinarizer(source) : GlobalHistogramBinarizer(source);
      final result = reader.decode(BinaryBitmap(binarizer));
      final text = result.text.trim();
      if (text.isEmpty) continue;

      String? pa;
      String? pn;
      final uri = Uri.tryParse(text);
      if (uri != null && uri.scheme.toLowerCase() == 'upi') {
        pa = uri.queryParameters['pa']?.trim();
        pn = uri.queryParameters['pn']?.trim();
      }
      return DecodedQrResult(rawText: text, upiId: pa, payeeName: pn);
    } catch (_) {
      // Try next binarizer
    }
  }
  return null;
}
