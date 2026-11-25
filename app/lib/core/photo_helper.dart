import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'theme.dart';

/// Prompts the user to capture via Camera or choose from Gallery,
/// then compresses the photo on-device (<200 KB target) with a raw fallback.
Future<Uint8List?> pickAndCompressPhoto(
  BuildContext context, {
  String title = 'Attach Photo Proof',
  bool highResForQr = false,
}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.infoBg,
                child: Icon(Icons.camera_alt_rounded, color: AppTheme.info),
              ),
              title: const Text('Take Photo (Camera)', style: TextStyle(fontWeight: FontWeight.w500)),
              subtitle: const Text('Recommended for live meter / receipt proof', style: TextStyle(fontSize: 12)),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.successBg,
                child: Icon(Icons.photo_library_rounded, color: AppTheme.success),
              ),
              title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w500)),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );

  if (source == null) return null;

  final picker = ImagePicker();
  final xfile = await picker.pickImage(
    source: source,
    maxWidth: highResForQr ? 1400 : 960,
    maxHeight: highResForQr ? 1400 : 960,
    imageQuality: highResForQr ? 95 : 65,
  );
  if (xfile == null) return null;

  final rawBytes = await xfile.readAsBytes();
  if (highResForQr) return rawBytes;
  try {
    final compressed = await FlutterImageCompress.compressWithList(
      rawBytes,
      minWidth: 800,
      minHeight: 800,
      quality: 58,
    );
    return compressed.isNotEmpty ? Uint8List.fromList(compressed) : rawBytes;
  } catch (_) {
    return rawBytes;
  }
}
