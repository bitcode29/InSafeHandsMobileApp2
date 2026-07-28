import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// API rejects individual base64 attachment fields above ~64KB.
/// Keep headroom so payloads with image + signature stay under gateway limits.
const int maxUploadDataUrlLength = 40000;

/// Picks a gallery image and returns a JPEG data URL within [maxUploadDataUrlLength].
Future<String?> pickCompressedImageDataUrl({
  ImagePicker? picker,
  ImageSource source = ImageSource.gallery,
}) async {
  final picked = await (picker ?? ImagePicker()).pickImage(
    source: source,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 70,
  );
  if (picked == null) return null;

  final bytes = await picked.readAsBytes();
  return bytesToJpegDataUrl(bytes);
}

/// Encodes [bytes] as a JPEG data URL, resizing/compressing until within API limits.
String bytesToJpegDataUrl(Uint8List bytes, {int maxLength = maxUploadDataUrlLength}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Unable to read image file');
  }

  var width = decoded.width > 960 ? 960 : decoded.width;
  while (width >= 160) {
    final resized = width == decoded.width
        ? decoded
        : img.copyResize(decoded, width: width);

    var quality = 70;
    while (quality >= 20) {
      final encoded = img.encodeJpg(resized, quality: quality);
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(encoded)}';
      if (dataUrl.length <= maxLength) {
        return dataUrl;
      }
      quality -= 10;
    }

    width = (width * 0.7).round();
  }

  throw const FormatException(
    'Image is too large. Please choose a smaller photo.',
  );
}

/// Ensures an existing data URL fits API limits (re-compresses when possible).
String ensureUploadDataUrl(String dataUrl, {int maxLength = maxUploadDataUrlLength}) {
  if (dataUrl.length <= maxLength) return dataUrl;

  final comma = dataUrl.indexOf(',');
  if (comma < 0) {
    throw const FormatException('Invalid image data');
  }

  final raw = base64Decode(dataUrl.substring(comma + 1));
  return bytesToJpegDataUrl(raw, maxLength: maxLength);
}

bool isUploadDataUrlTooLarge(String? value) =>
    value != null && value.trim().isNotEmpty && value.length > maxUploadDataUrlLength;

String uploadTooLargeMessage(String label) =>
    '$label is too large. Please use a smaller image or retake the photo.';
