import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/widgets/submission_history_view.dart';

/// EHS Inspection with Auth0App-style top icons.
class InspectionScreen extends StatefulWidget {
  const InspectionScreen({super.key});

  @override
  State<InspectionScreen> createState() => _InspectionScreenState();
}

class _InspectionScreenState extends State<InspectionScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _modules = [ModuleKind.inspection];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
                  modules: _modules,
                  initialModule: ModuleKind.inspection,
                  showCreateButton: true,
                  onCreate: () =>
                      context.go(ModuleKind.inspection.createRoute),
                ),
                _InspectionCreateTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectionCreateTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        onTap: () => context.go(ModuleKind.inspection.createRoute),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 72,
              height: 72,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.brandYellow,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.visibility_outlined,
                  size: 34,
                  color: AppColors.brandBlack,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Inspection',
              style: AppTypography.iconLabelStyle(
                color: AppColors.brandYellow,
                selected: true,
              ).copyWith(decorationColor: AppColors.brandYellow),
            ),
          ],
        ),
      ),
    );
  }
}
