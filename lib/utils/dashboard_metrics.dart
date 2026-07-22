class DashboardMetric {
  const DashboardMetric({required this.label, required this.count});

  final String label;
  final dynamic count;
}

/// Maps dashboard card labels to checklist / list routes (MobileWeb count-widget).
String? dashboardListRouteForLabel(String label) {
  final key = label.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
  return switch (key) {
    'safetyimprovementslip' ||
    'safetyimprovement' ||
    'sis' =>
      '/home/checklist?module=sis',
    'inspection' || 'ehsinspection' => '/home/inspections',
    'workpermit' || 'ptw' => '/home/checklist?module=ptw',
    'nearmiss' => '/home/incident',
    'toolboxtalk' || 'tbt' => '/home/checklist?module=tbt',
    'suggestion' || 'ehssuggestion' => '/home/checklist?module=suggestion',
    'walktalk' || 'walkandtalk' => '/home/checklist?module=walk-and-talk',
    'fieldserviceemployees' ||
    'fieldservice' ||
    'fse' =>
      '/home/checklist?module=fse',
    _ => null,
  };
}

/// Parses one dashboard tab's models — matches MobileWeb count-widget behavior.
List<DashboardMetric> metricsForDashboardTab(
  List<dynamic> dashboardData,
  int tabIndex,
) {
  if (dashboardData.isEmpty) return [];

  final safeIndex = tabIndex.clamp(0, dashboardData.length - 1);
  final data = dashboardData[safeIndex];
  final map =
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  final models = map['models'] is List ? map['models'] as List : const [];

  if (models.isEmpty) {
    final label = map['name']?.toString() ??
        map['title']?.toString() ??
        map['module']?.toString() ??
        'Summary';
    final count = map['count'] ?? map['value'] ?? map['total'] ?? 0;
    return [DashboardMetric(label: label, count: count)];
  }

  final items = <DashboardMetric>[];
  final seenLabels = <String>{};
  for (final model in models) {
    final m =
        model is Map ? Map<String, dynamic>.from(model) : <String, dynamic>{};
    final label =
        m['name']?.toString() ?? m['status']?.toString() ?? 'Count';
    if (label == 'RedYellowCard' || !seenLabels.add(label)) continue;
    items.add(
      DashboardMetric(
        label: label,
        count: m['count'] ?? m['value'] ?? m['total'] ?? 0,
      ),
    );
  }
  return items;
}

/// Returns duplicate labels if all tabs were flattened (the old bug).
List<String> duplicateLabelsIfFlattened(List<dynamic> dashboardData) {
  final labels = <String>[];
  for (final data in dashboardData) {
    final map =
        data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    final models = map['models'] is List ? map['models'] as List : const [];
    for (final model in models) {
      final m =
          model is Map ? Map<String, dynamic>.from(model) : <String, dynamic>{};
      final label = m['name']?.toString();
      if (label != null && label != 'RedYellowCard') labels.add(label);
    }
  }
  final counts = <String, int>{};
  for (final label in labels) {
    counts[label] = (counts[label] ?? 0) + 1;
  }
  return counts.entries
      .where((e) => e.value > 1)
      .map((e) => e.key)
      .toList();
}
