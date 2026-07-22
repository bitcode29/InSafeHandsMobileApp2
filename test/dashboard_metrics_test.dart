import 'package:flutter_test/flutter_test.dart';
import 'package:insafehands/utils/dashboard_metrics.dart';

void main() {
  final sampleApiData = [
    {
      'models': [
        {'name': 'Inspection', 'count': 1},
        {'name': 'Work Permit', 'count': 2},
        {'name': 'RedYellowCard', 'count': 3},
        {'name': 'Inspection', 'count': 99},
      ],
    },
    {
      'models': [
        {'name': 'Inspection', 'count': 4},
        {'name': 'Suggestion', 'count': 5},
      ],
    },
  ];

  test('one tab has no duplicate labels', () {
    final metrics = metricsForDashboardTab(sampleApiData, 0);
    final labels = metrics.map((m) => m.label).toList();

    expect(labels, ['Inspection', 'Work Permit']);
    expect(labels.length, labels.toSet().length);
  });

  test('RedYellowCard is excluded like MobileWeb', () {
    final metrics = metricsForDashboardTab(sampleApiData, 0);
    expect(metrics.any((m) => m.label == 'RedYellowCard'), isFalse);
  });

  test('flattening all tabs would duplicate labels', () {
    final dupes = duplicateLabelsIfFlattened(sampleApiData);
    expect(dupes, contains('Inspection'));
  });

  test('each tab is independent', () {
    final tab0 = metricsForDashboardTab(sampleApiData, 0);
    final tab1 = metricsForDashboardTab(sampleApiData, 1);

    expect(tab0.map((m) => m.label), ['Inspection', 'Work Permit']);
    expect(tab1.map((m) => m.label), ['Inspection', 'Suggestion']);
    expect(tab0.first.count, 1);
    expect(tab1.first.count, 4);
  });

  test('dashboard labels map to list routes', () {
    expect(dashboardListRouteForLabel('Work Permit'),
        '/home/checklist?module=ptw');
    expect(dashboardListRouteForLabel('ToolboxTalk'),
        '/home/checklist?module=tbt');
    expect(dashboardListRouteForLabel('Safety Improvement Slip'),
        '/home/checklist?module=sis');
    expect(dashboardListRouteForLabel('NearMiss'), '/home/incident');
    expect(dashboardListRouteForLabel('Inspection'), '/home/inspections');
    expect(dashboardListRouteForLabel('Unknown Module'), isNull);
  });
}
