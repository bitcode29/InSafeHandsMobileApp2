import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:insafehands/widgets/access_denied_panel.dart';
import 'package:insafehands/widgets/submission_history_view.dart';
import 'package:provider/provider.dart';

/// Incident / Near Miss history with Auth0App-style top icons.
class IncidentScreen extends StatefulWidget {
  const IncidentScreen({super.key});

  @override
  State<IncidentScreen> createState() => _IncidentScreenState();
}

class _IncidentScreenState extends State<IncidentScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _modules = [ModuleKind.nearMiss];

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
                  stripModules: dashboardModuleStrip,
                  initialModule: ModuleKind.nearMiss,
                  showCreateButton: true,
                  onCreate: () =>
                      context.go(ModuleKind.nearMiss.createRoute),
                ),
                const _IncidentCreateTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IncidentCreateTab extends StatelessWidget {
  const _IncidentCreateTab();

  @override
  Widget build(BuildContext context) {
    final access = context.watch<RoleAccessProvider>();
    final kind = ModuleKind.nearMiss;

    if (!access.loaded || access.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!access.canCreate(kind)) {
      return AccessDeniedPanel(
        accessTitle: access.deniedTitle(
          kind: kind,
          action: RoleAccessAction.create,
        ),
        categoryHint: kind.accessCategory,
        showBack: false,
      );
    }

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF8E8),
            Color(0xFFFFF1C2),
            Color(0xFFFFF8E8),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.brandYellow,
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandBlue.withValues(alpha: 0.1),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  size: 40,
                  color: AppColors.brandBlue,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Near Miss',
                textAlign: TextAlign.center,
                style: AppTypography.pageTitleStyle(color: AppColors.brandBlue),
              ),
              const SizedBox(height: 8),
              Text(
                'Start a new near-miss report to capture location, description, and action taken.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyStyle(color: Colors.grey.shade700)
                    .copyWith(height: 1.4),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: AppColors.brandYellow,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 2,
                  shadowColor: AppColors.brandBlue.withValues(alpha: 0.2),
                  child: InkWell(
                    onTap: () => context.go(ModuleKind.nearMiss.createRoute),
                    borderRadius: BorderRadius.circular(14),
                    splashColor: AppColors.brandYellowHover,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 20,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: AppColors.brandBlack,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'New Near Miss',
                            style: AppTypography.buttonStyle(
                              color: AppColors.brandBlack,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.brandBlack,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}
