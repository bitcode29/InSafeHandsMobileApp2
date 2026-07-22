import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:insafehands/utils/image_upload.dart';

void main() {
  test('bytesToJpegDataUrl keeps output within API limit', () {
    final large = img.encodeJpg(
      img.Image(width: 2400, height: 1800),
      quality: 95,
    );

    final dataUrl = bytesToJpegDataUrl(Uint8List.fromList(large));

    expect(dataUrl.startsWith('data:image/jpeg;base64,'), isTrue);
    expect(dataUrl.length, lessThanOrEqualTo(maxUploadDataUrlLength));
    expect(base64Decode(dataUrl.split(',').last), isNotEmpty);
  });
}
