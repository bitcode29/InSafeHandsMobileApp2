import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:insafehands/widgets/access_denied_panel.dart';
import 'package:provider/provider.dart';

/// Module hub with Create New navigation.
class ModuleScreen extends StatelessWidget {
  const ModuleScreen({super.key, required this.kind});

  final ModuleKind kind;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<RoleAccessProvider>();

    if (!access.loaded || access.loading) {
      return const ColoredBox(
        color: AppColors.cream,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final canCreate = access.canCreate(kind);
    final canView = access.canView(kind);

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          Expanded(
            child: !canView && !canCreate
                ? AccessDeniedPanel(
                    accessTitle: access.deniedTitle(
                      kind: kind,
                      action: RoleAccessAction.view,
                    ),
                    categoryHint: kind.accessCategory,
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: AppColors.softYellow,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Icon(
                              kind.icon,
                              size: 42,
                              color: AppColors.brandBlue,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            kind.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                              color: AppColors.brandBlue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            kind.subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color:
                                  AppColors.brandBlue.withValues(alpha: 0.75),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(200, 48),
                            ),
                            onPressed: canCreate
                                ? () => context.go(kind.createRoute)
                                : null,
                            child: const Text('Create New'),
                          ),
                          if (!canCreate) ...[
                            const SizedBox(height: 8),
                            Text(
                              'No Create access for your role',
                              style: TextStyle(
                                color: AppColors.brandBlue
                                    .withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(200, 48),
                              foregroundColor: AppColors.brandBlue,
                              side: const BorderSide(
                                color: AppColors.brandBlue,
                              ),
                            ),
                            onPressed: canView
                                ? () => context.go(kind.postSaveRoute)
                                : null,
                            child: const Text('View List'),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
