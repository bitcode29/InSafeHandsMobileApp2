import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Signals submission-history lists to reload after create/update/approve.
class SubmissionHistoryRefresh {
  SubmissionHistoryRefresh._();

  static final ValueNotifier<int> tick = ValueNotifier<int>(0);

  static void bump() => tick.value++;

  /// Invalidate lists, then navigate to the module history route.
  static void go(BuildContext context, String route) {
    bump();
    context.go(route);
  }
}
