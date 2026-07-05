import 'package:flutter/material.dart';

/// Shared page spacing — extra right inset keeps cards off the screen edge.
class AppLayout {
  AppLayout._();

  static const double horizontalLeft = 16;
  static const double horizontalRight = 28;

  static const EdgeInsets page = EdgeInsets.fromLTRB(
    horizontalLeft,
    16,
    horizontalRight,
    24,
  );

  static const EdgeInsets pageGrid = EdgeInsets.fromLTRB(
    horizontalLeft,
    16,
    horizontalRight,
    24,
  );

  static const EdgeInsets list = EdgeInsets.fromLTRB(
    horizontalLeft,
    4,
    horizontalRight,
    20,
  );

  static const EdgeInsets searchRow = EdgeInsets.fromLTRB(
    horizontalLeft,
    8,
    horizontalRight,
    8,
  );

  static SliverGridDelegate dashboardGrid({int crossAxisCount = 2}) {
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.12,
    );
  }

  static SliverGridDelegate moduleGrid({int crossAxisCount = 3}) {
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 14,
      crossAxisSpacing: 12,
      childAspectRatio: 0.82,
    );
  }
}
