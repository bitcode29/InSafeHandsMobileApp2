import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/widgets/app_metric_card.dart';
import 'package:insafehands/widgets/submission_history_view.dart';

/// Checklist with Submission History + Create New tabs (Auth0App layout).
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, this.initialModule});

  final ModuleKind? initialModule;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _checklistModules = [
    ModuleKind.suggestion,
    ModuleKind.toolboxTalk,
    ModuleKind.workPermit,
    ModuleKind.walkAndTalk,
    ModuleKind.fieldService,
    ModuleKind.safetyImprovement,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void didUpdateWidget(covariant ChecklistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialModule != null &&
        widget.initialModule != oldWidget.initialModule &&
        _tabController.index != 0) {
      _tabController.index = 0;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          Material(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.brandBlack,
              unselectedLabelColor: Colors.grey.shade600,
              indicatorColor: AppColors.brandYellow,
              indicatorWeight: 3,
              labelStyle: AppTypography.tabStyle(selected: true),
              unselectedLabelStyle: AppTypography.tabStyle(),
              tabs: const [
                Tab(text: 'Submission History'),
                Tab(text: 'Create New'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                SubmissionHistoryView(
                  key: ValueKey(widget.initialModule ?? ModuleKind.suggestion),
                  modules: _checklistModules,
                  initialModule:
                      widget.initialModule ?? ModuleKind.suggestion,
                ),
                _CreateNewTab(modules: _checklistModules),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateNewTab extends StatelessWidget {
  const _CreateNewTab({required this.modules});

  final List<ModuleKind> modules;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        // Same top icon style on Create New — tap opens create form.
        Expanded(
          child: GridView.builder(
            padding: AppLayout.pageGrid,
            gridDelegate: AppLayout.moduleGrid(),
            itemCount: modules.length,
            itemBuilder: (context, index) {
              final kind = modules[index];
              return AppMetricCard(
                icon: kind.icon,
                label: kind.shortName,
                iconStyle: AppMetricIconStyle.yellowCircle,
                onTap: () => context.go(kind.createRoute),
              );
            },
          ),
        ),
      ],
    );
  }
}
