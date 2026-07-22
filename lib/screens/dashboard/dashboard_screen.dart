import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/dashboard_metrics.dart';
import 'package:insafehands/widgets/app_metric_card.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Modern Task Summary dashboard — Auth0App colors, grid metrics.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _api = ApiService();
  final _dateFormat = DateFormat('MM/dd/yy');

  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now();
  bool _showSearch = false;
  bool _loading = false;
  int _selectedTabIndex = 0;
  List<dynamic> _dashboardData = [];

  static const _tabLabels = [
    'Plan for a Day',
    'Pending with Me',
    'Pending with Others',
  ];

  static const _tabIcons = [
    Icons.calendar_today_rounded,
    Icons.psychology_alt_outlined,
    Icons.groups_outlined,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDashboard());
  }

  Future<void> _loadDashboard() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _loading = true);
    try {
      final result = await _api.getDashboardCounts(
        userId: user.id,
        startDate: _start,
        endDate: _end,
      );
      if (!mounted) return;
      setState(() {
        _dashboardData = result.data ?? [];
        _loading = false;
        _showSearch = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.brandBlue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.brandBlue,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _end.isBefore(_start) ? _start : _end,
      firstDate: _start,
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.brandBlue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.brandBlue,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _end = picked);
  }

  List<_MetricItem> _metricsForSelectedTab() {
    return metricsForDashboardTab(_dashboardData, _selectedTabIndex)
        .map((m) => _MetricItem(label: m.label, count: m.count))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final greetingName = user == null
        ? ''
        : (user.firstName.isNotEmpty ? user.firstName : user.userName);
    final metrics = _metricsForSelectedTab();
    final tabCount = _dashboardData.isEmpty ? _tabLabels.length : _dashboardData.length;

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          _DashboardHeader(
            startLabel: _dateFormat.format(_start),
            endLabel: _dateFormat.format(_end),
            greetingName: greetingName,
            showSearch: _showSearch,
            onToggleSearch: () => setState(() => _showSearch = !_showSearch),
          ),
          if (!_loading && _dashboardData.isNotEmpty)
            _DashboardIconTabBar(
              labels: _tabLabels.take(tabCount).toList(),
              icons: _tabIcons.take(tabCount).toList(),
              selectedIndex: _selectedTabIndex.clamp(0, tabCount - 1),
              onSelected: (index) => setState(() => _selectedTabIndex = index),
            ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: _showSearch
                ? _DateFilterBar(
                    startLabel: _dateFormat.format(_start),
                    endLabel: _dateFormat.format(_end),
                    onPickStart: _pickStart,
                    onPickEnd: _pickEnd,
                    onSearch: _loadDashboard,
                    onClear: () {
                      setState(() {
                        _start = DateTime.now();
                        _end = DateTime.now();
                      });
                      _loadDashboard();
                    },
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : metrics.isEmpty
                    ? _EmptyDashboard(onRefresh: _loadDashboard)
                    : RefreshIndicator(
                        color: AppColors.brandBlue,
                        onRefresh: _loadDashboard,
                        child: GridView.builder(
                          padding: AppLayout.pageGrid,
                          physics: const AlwaysScrollableScrollPhysics(),
                          gridDelegate: AppLayout.dashboardGrid(),
                          itemCount: metrics.length,
                          itemBuilder: (context, index) {
                            final item = metrics[index];
                            final listRoute =
                                dashboardListRouteForLabel(item.label);
                            return AppMetricCard(
                              icon: moduleIconFor(item.label),
                              count: item.count,
                              label: item.label,
                              layout: AppMetricCardLayout.horizontal,
                              onTap: listRoute == null
                                  ? null
                                  : () => context.go(listRoute),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _MetricItem {
  const _MetricItem({required this.label, required this.count});

  final String label;
  final dynamic count;
}

class _DashboardIconTabBar extends StatelessWidget {
  const _DashboardIconTabBar({
    required this.labels,
    required this.icons,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final List<IconData> icons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(
        AppLayout.horizontalLeft,
        12,
        AppLayout.horizontalRight,
        10,
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: _DashboardIconTab(
                icon: icons[i],
                label: labels[i],
                selected: selectedIndex == i,
                onTap: () => onSelected(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardIconTab extends StatelessWidget {
  const _DashboardIconTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      preferBelow: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.softYellow
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 26,
                    color: selected
                        ? AppColors.brandBlue
                        : AppColors.brandBlue.withValues(alpha: 0.55),
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 180),
                  crossFadeState: selected
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  firstChild: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: AppColors.brandBlue.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                  secondChild:
                      const SizedBox(width: double.infinity, height: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.startLabel,
    required this.endLabel,
    required this.greetingName,
    required this.showSearch,
    required this.onToggleSearch,
  });

  final String startLabel;
  final String endLabel;
  final String greetingName;
  final bool showSearch;
  final VoidCallback onToggleSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.brandYellow,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 4, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 14,
                        color: AppColors.brandBlue,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '$startLabel  –  $endLabel',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandBlue,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
                child: IconButton(
                  tooltip: 'Filter dates',
                  onPressed: onToggleSearch,
                  icon: Icon(
                    showSearch
                        ? Icons.expand_less_rounded
                        : Icons.edit_calendar_rounded,
                    color: AppColors.brandBlue,
                  ),
                ),
              ),
            ],
          ),
          if (greetingName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Hi, $greetingName',
              style: TextStyle(
                color: AppColors.brandBlue.withValues(alpha: 0.85),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DateFilterBar extends StatelessWidget {
  const _DateFilterBar({
    required this.startLabel,
    required this.endLabel,
    required this.onPickStart,
    required this.onPickEnd,
    required this.onSearch,
    required this.onClear,
  });

  final String startLabel;
  final String endLabel;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final VoidCallback onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _DateChip(
                  label: 'Start',
                  value: startLabel,
                  onTap: onPickStart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateChip(
                  label: 'End',
                  value: endLabel,
                  onTap: onPickEnd,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onSearch,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandBlue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: const Text('Apply'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onClear,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brandBlue,
                    side: const BorderSide(color: AppColors.brandBlue),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Today'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.brandBlue.withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.brandBlue.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(
                  Icons.event_rounded,
                  size: 16,
                  color: AppColors.brandBlue,
                ),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandBlue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.brandBlue,
      onRefresh: onRefresh,
      child: ListView(
        children: [
          const SizedBox(height: 100),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.softYellow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.insights_rounded,
                size: 36,
                color: AppColors.brandBlue,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'No dashboard data yet',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.brandBlue,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Pull to refresh or adjust the date range.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.brandBlue.withValues(alpha: 0.65),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
