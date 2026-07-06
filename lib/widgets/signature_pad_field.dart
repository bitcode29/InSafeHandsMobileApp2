import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/utils/project_users.dart';

/// Simple signature pad that exports a base64 PNG data URL.
class SignaturePadField extends StatefulWidget {
  const SignaturePadField({
    super.key,
    required this.onSignatureChanged,
    this.initialData,
  });

  final ValueChanged<String> onSignatureChanged;
  final String? initialData;

  @override
  State<SignaturePadField> createState() => _SignaturePadFieldState();
}

class _SignaturePadFieldState extends State<SignaturePadField> {
  final List<Offset?> _points = [];
  final GlobalKey _boundaryKey = GlobalKey();
  bool _editing = true;
  Uint8List? _previewBytes;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  void _loadInitial() {
    final bytes = Base64Image.decode(widget.initialData);
    if (bytes != null && bytes.isNotEmpty) {
      _previewBytes = Uint8List.fromList(bytes);
      _editing = false;
    }
  }

  Future<void> _export() async {
    final boundary = _boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;
    final image = await boundary.toImage(pixelRatio: 2);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return;
    final encoded = base64Encode(byteData.buffer.asUint8List());
    final dataUrl = 'data:image/png;base64,$encoded';
    widget.onSignatureChanged(dataUrl);
    setState(() {
      _previewBytes = byteData.buffer.asUint8List();
      _editing = false;
    });
  }

  void _clear() {
    setState(() {
      _points.clear();
      _previewBytes = null;
      _editing = true;
    });
    widget.onSignatureChanged('');
  }

  @override
  Widget build(BuildContext context) {
    if (!_editing && _previewBytes != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(_previewBytes!, height: 140, fit: BoxFit.contain),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _clear,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit signature'),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _boundaryKey,
          child: Container(
            height: 140,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: GestureDetector(
              onPanUpdate: (details) {
                setState(() => _points.add(details.localPosition));
              },
              onPanEnd: (_) => setState(() => _points.add(null)),
              child: CustomPaint(
                painter: _SignaturePainter(_points),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton(onPressed: _clear, child: const Text('Clear')),
            const Spacer(),
            ElevatedButton(
              onPressed: _points.whereType<Offset>().isEmpty ? null : _export,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlack,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Save signature'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter(this.points);

  final List<Offset?> points;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.brandBlack
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      if (p1 != null && p2 != null) {
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
