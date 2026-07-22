import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/utils/work_permit_history.dart';

/// Segmented phase ring — mirrors MobileWeb `getCircleSegments` conic gradient.
class WorkPermitPhaseProgress extends StatelessWidget {
  const WorkPermitPhaseProgress({
    super.key,
    required this.item,
    this.size = 44,
  });

  final Map<String, dynamic> item;
  final double size;

  static const _segmentColors = [
    Color(0xFF96D5B7),
    Color(0xFF3CD990),
    Color(0xFF1A8F59),
    Color(0xFF004827),
  ];

  static const _trackColor = Color(0xFFD8D8D8);

  @override
  Widget build(BuildContext context) {
    final phase = WorkPermitHistory.phaseNo(item);
    if (phase <= 0) return const SizedBox.shrink();

    final segments = WorkPermitHistory.circleSegmentDegrees(item);
    final innerSize = size * 0.52;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                startAngle: -math.pi / 2,
                colors: _gradientColors(segments),
                stops: _gradientStops(segments),
              ),
            ),
          ),
          Container(
            width: innerSize,
            height: innerSize,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            alignment: Alignment.center,
            child: Text(
              '$phase',
              style: AppTypography.cardTitleStyle(
                color: AppColors.brandBlack,
              ).copyWith(fontSize: size * 0.38, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  static List<Color> _gradientColors(List<double> segmentDegrees) {
    final colors = <Color>[];
    var hasSegment = false;

    for (var i = 0; i < segmentDegrees.length; i++) {
      if (segmentDegrees[i] <= 0) continue;
      hasSegment = true;
      colors.addAll([_segmentColors[i], _segmentColors[i]]);
    }

    if (!hasSegment) {
      return [_trackColor, _trackColor];
    }

    colors.addAll([_trackColor, _trackColor]);
    return colors;
  }

  static List<double> _gradientStops(List<double> segmentDegrees) {
    final stops = <double>[];
    var position = 0.0;
    var hasSegment = false;

    for (final degrees in segmentDegrees) {
      if (degrees <= 0) continue;
      hasSegment = true;
      final end = position + degrees / 360.0;
      stops.addAll([position, end]);
      position = end;
    }

    if (!hasSegment) return const [0, 1];

    stops.addAll([position, 1.0]);
    return stops;
  }
}
