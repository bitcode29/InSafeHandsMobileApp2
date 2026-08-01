import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/widgets/app_snack.dart';

/// Simple initials pad that exports a base64 PNG data URL.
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
  static const _padHeight = 140.0;

  final List<Offset?> _points = [];
  final GlobalKey _boundaryKey = GlobalKey();
  bool _editing = true;
  bool _signing = false;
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
    final image = await boundary.toImage(pixelRatio: 1);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return;
    image.dispose();
    try {
      final dataUrl = bytesToJpegDataUrl(byteData.buffer.asUint8List());
      widget.onSignatureChanged(dataUrl);
      setState(() {
        _previewBytes = byteData.buffer.asUint8List();
        _editing = false;
        _signing = false;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Initials');
    }
  }

  void _clear() {
    setState(() {
      _points.clear();
      _previewBytes = null;
      _editing = true;
      _signing = false;
    });
    widget.onSignatureChanged('');
  }

  void _onStrokeStart(DragStartDetails details) {
    setState(() {
      _signing = true;
      _points.add(details.localPosition);
    });
  }

  void _onStrokeUpdate(DragUpdateDetails details) {
    setState(() => _points.add(details.localPosition));
  }

  void _onStrokeEnd(DragEndDetails details) {
    setState(() {
      _points.add(null);
      _signing = false;
    });
  }

  Widget _buildPad() {
    return RepaintBoundary(
      key: _boundaryKey,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: Colors.white,
          child: SizedBox(
            height: _padHeight,
            width: double.infinity,
            // Eager pan wins over parent ListView/ScrollView so the form
            // does not scroll while the user is drawing initials.
            child: RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: <Type, GestureRecognizerFactory>{
                _EagerPanGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                        _EagerPanGestureRecognizer>(
                  () => _EagerPanGestureRecognizer(),
                  (_EagerPanGestureRecognizer instance) {
                    instance
                      ..onStart = _onStrokeStart
                      ..onUpdate = _onStrokeUpdate
                      ..onEnd = _onStrokeEnd
                      ..onCancel = () {
                        if (!mounted) return;
                        setState(() {
                          _points.add(null);
                          _signing = false;
                        });
                      };
                  },
                ),
              },
              child: CustomPaint(
                painter: _SignaturePainter(_points),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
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
              child: Image.memory(
                _previewBytes!,
                height: _padHeight,
                width: double.infinity,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _clear,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit initials'),
            ),
          ),
        ],
      );
    }

    return NotificationListener<ScrollNotification>(
      // Block scroll notifications bubbling from this subtree while signing.
      onNotification: (_) => _signing,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: _buildPad(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(onPressed: _clear, child: const Text('Clear')),
              const Spacer(),
              FilledButton(
                onPressed: _points.whereType<Offset>().isEmpty ? null : _export,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandBlue,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      AppColors.brandBlue.withValues(alpha: 0.45),
                  disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
                  minimumSize: const Size(0, 48),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Save initials'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Always claims the pan so parent scrollables cannot take over mid-stroke.
class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void rejectGesture(int pointer) {
    acceptGesture(pointer);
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
