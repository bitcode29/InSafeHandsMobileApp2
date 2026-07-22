import 'package:flutter/material.dart';

/// Helpers for notification list text.
/// API often sends full HTML email in `templateBody`; list must never show that.
class NotificationText {
  NotificationText._();

  static const _templateNames = <int, String>{
    1: 'Safety Improvement Slip',
    2: 'Safety Improvement Slip',
    3: 'Safety Improvement Slip',
    4: 'Safety Improvement Slip',
    5: 'Inspection',
    6: 'Inspection',
    7: 'Inspection',
    8: 'Work Permit',
    9: 'Work Permit',
    10: 'Work Permit',
    11: 'Work Permit',
    12: 'Work Permit',
    13: 'Walk & Talk',
    14: 'Red Yellow Card',
    15: 'Suggestion',
    16: 'Near Miss',
    18: 'Field Service Employees',
    19: 'Toolbox Talk',
  };

  static const _templateIcons = <int, IconData>{
    1: Icons.health_and_safety_outlined,
    2: Icons.health_and_safety_outlined,
    3: Icons.health_and_safety_outlined,
    4: Icons.health_and_safety_outlined,
    5: Icons.visibility_outlined,
    6: Icons.visibility_outlined,
    7: Icons.visibility_outlined,
    8: Icons.assignment_outlined,
    9: Icons.assignment_outlined,
    10: Icons.assignment_outlined,
    11: Icons.assignment_outlined,
    12: Icons.assignment_outlined,
    13: Icons.record_voice_over_outlined,
    14: Icons.style_outlined,
    15: Icons.lightbulb_outline_rounded,
    16: Icons.car_crash_outlined,
    18: Icons.support_agent_outlined,
    19: Icons.handyman_outlined,
  };

  /// Normalize API keys (camelCase / PascalCase / snake_case).
  static Map<String, dynamic> normalize(Map<String, dynamic> item) {
    final out = Map<String, dynamic>.from(item);
    void alias(String canonical, List<String> keys) {
      if (out[canonical] != null) return;
      for (final key in keys) {
        if (out[key] != null) {
          out[canonical] = out[key];
          return;
        }
      }
    }

    alias('smsText', ['SmsText', 'sms_text', 'SMSText']);
    alias('templateBody', ['TemplateBody', 'template_body']);
    alias('templateId', ['TemplateId', 'template_id']);
    alias('isActive', ['IsActive', 'is_active']);
    alias('date', ['Date', 'createdDate', 'CreatedDate']);
    alias('readDate', ['ReadDate', 'read_date']);
    alias('message', ['Message']);
    alias('id', ['Id', 'ID']);
    return out;
  }

  static int templateIdOf(Map<String, dynamic> item) {
    final value = item['templateId'];
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String moduleNameOf(Map<String, dynamic> item) {
    final id = templateIdOf(item);
    return _templateNames[id] ?? 'In Safe Hands';
  }

  static String titleOf(Map<String, dynamic> item) {
    return 'EHS- ${moduleNameOf(item)}';
  }

  static IconData iconOf(Map<String, dynamic> item) {
    return _templateIcons[templateIdOf(item)] ?? Icons.notifications_outlined;
  }

  /// List preview — never returns HTML/CSS markup.
  static String previewOf(Map<String, dynamic> item, {int maxLength = 90}) {
    final normalized = normalize(item);

    final sms = _asCleanText(normalized['smsText']);
    if (sms != null) return _truncate(sms, maxLength);

    final message = _asCleanText(normalized['message']);
    if (message != null) return _truncate(message, maxLength);

    final body = normalized['templateBody']?.toString() ?? '';
    if (body.isNotEmpty) {
      final extracted = _extractReadableText(body);
      if (extracted != null) return _truncate(extracted, maxLength);
    }

    return 'New ${moduleNameOf(normalized)} notification';
  }

  /// Full plain-text message for the detail screen.
  static String detailTextOf(Map<String, dynamic> item) {
    final normalized = normalize(item);

    final sms = _asCleanText(normalized['smsText']);
    if (sms != null && sms.isNotEmpty) return sms;

    final message = _asCleanText(normalized['message']);
    if (message != null && message.isNotEmpty) return message;

    final body = normalized['templateBody']?.toString() ?? '';
    if (body.isNotEmpty) {
      final extracted = _extractReadableText(body);
      if (extracted != null && extracted.isNotEmpty) return extracted;
    }

    return 'No content available';
  }

  /// Prefer raw smsText for detail header card (even if long).
  static String? smsTextOf(Map<String, dynamic> item) {
    return _asCleanText(normalize(item)['smsText']);
  }

  static String? _asCleanText(dynamic value) {
    if (value == null) return null;
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    if (_looksLikeMarkup(raw)) {
      final extracted = _extractReadableText(raw);
      return extracted;
    }
    return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool _looksLikeMarkup(String value) {
    final lower = value.toLowerCase();
    return lower.contains('<') ||
        lower.contains('xmlns') ||
        lower.contains('<!doctype') ||
        lower.contains('content-type') ||
        lower.contains('@media') ||
        lower.contains('text/html') ||
        lower.contains('&lt;');
  }

  static bool _stillLooksLikeMarkup(String value) {
    final lower = value.toLowerCase();
    return lower.contains('<') ||
        lower.contains('>') ||
        lower.contains('xmlns') ||
        lower.contains('@media') ||
        lower.contains('content-type') ||
        lower.contains('{') ||
        lower.contains('}') ||
        lower.contains('important') ||
        lower.contains('viewport') ||
        lower.contains('doctype') ||
        lower.contains('charset') ||
        lower.contains('u-row') ||
        lower.contains('u-col');
  }

  /// Pull human-readable text from HTML email templates.
  static String? _extractReadableText(String html) {
    var text = html;

    // Decode entities first so tags encoded as &lt;div&gt; can be removed.
    text = _decodeEntities(text);

    // Keep only body content when present.
    final bodyMatch = RegExp(
      r'<body[^>]*>([\s\S]*?)</body>',
      caseSensitive: false,
    ).firstMatch(text);
    if (bodyMatch != null) {
      text = bodyMatch.group(1) ?? text;
    }

    // Drop non-visible sections.
    text = text.replaceAll(
      RegExp(r'<script[\s\S]*?</script>', caseSensitive: false),
      ' ',
    );
    text = text.replaceAll(
      RegExp(r'<style[\s\S]*?</style>', caseSensitive: false),
      ' ',
    );
    text = text.replaceAll(
      RegExp(r'<head[\s\S]*?</head>', caseSensitive: false),
      ' ',
    );
    text = text.replaceAll(
      RegExp(r'<!--[\s\S]*?-->'),
      ' ',
    );

    // Convert breaks to spaces.
    text = text.replaceAll(
      RegExp(r'<(br|/?p|/?div|/?li|/?tr|/?td|/?th|/?h[1-6]|/?span)[^>]*>',
          caseSensitive: false),
      ' ',
    );

    // Remove all remaining tags (including malformed ones).
    text = text.replaceAll(RegExp(r'<[^>]*>'), ' ');
    // Remove any leftover angle-bracket fragments.
    text = text.replaceAll(RegExp(r'[<>]'), ' ');

    text = _decodeEntities(text);
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Drop common email boilerplate noise.
    text = text
        .replaceAll(
          RegExp(r'This is System Generated Mail\.?\s*Please do not reply\.?',
              caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (text.isEmpty || _stillLooksLikeMarkup(text)) {
      return null;
    }

    // Prefer a sentence that looks like a real notification line.
    final sentences = text
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.length > 12 && !_stillLooksLikeMarkup(s))
        .toList();
    if (sentences.isNotEmpty) {
      return sentences.first;
    }

    return text;
  }

  static String _decodeEntities(String text) {
    return text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
          final code = int.tryParse(m.group(1) ?? '');
          if (code == null) return ' ';
          return String.fromCharCode(code);
        })
        .replaceAll(RegExp(r'&[a-zA-Z]+;'), ' ');
  }

  static String _truncate(String text, int maxLength) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= maxLength) return clean;
    return '${clean.substring(0, maxLength).trim()}...';
  }
}
