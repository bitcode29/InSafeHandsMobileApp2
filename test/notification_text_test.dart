import 'package:flutter_test/flutter_test.dart';
import 'package:insafehands/utils/notification_text.dart';

void main() {
  test('preview prefers plain smsText', () {
    final preview = NotificationText.previewOf({
      'templateId': 15,
      'smsText': 'Suggestion assigned to you',
      'templateBody': '<html><body><style>.x{}</style>Hello</body></html>',
    });
    expect(preview, 'Suggestion assigned to you');
  });

  test('preview never returns html markup', () {
    final preview = NotificationText.previewOf({
      'templateId': 15,
      'smsText': '',
      'templateBody': '''
        <html xmlns="http://www.w3.org/1999/xhtml">
          <head><style>@media (max-width: 620px) { .u-row { width: 100% !important; } }</style></head>
          <body><p>Your suggestion #77 is pending for approval.</p></body>
        </html>
      ''',
    });
    expect(preview.toLowerCase().contains('<html'), isFalse);
    expect(preview.toLowerCase().contains('@media'), isFalse);
    expect(preview.toLowerCase().contains('xmlns'), isFalse);
    expect(preview.contains('pending for approval'), isTrue);
  });

  test('preview falls back to module label when only markup exists', () {
    final preview = NotificationText.previewOf({
      'templateId': 8,
      'templateBody':
          '<html><head><style>.u-row{}</style></head><body></body></html>',
    });
    expect(preview, 'New Work Permit notification');
  });
}
