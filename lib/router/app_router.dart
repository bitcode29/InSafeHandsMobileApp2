import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:insafehands/screens/checklist/checklist_screen.dart';
import 'package:insafehands/screens/dashboard/dashboard_screen.dart';
import 'package:insafehands/screens/field_service/create_field_service_screen.dart';
import 'package:insafehands/screens/field_service/create_loto_permit_screen.dart';
import 'package:insafehands/screens/home/home_shell.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/screens/incident/incident_screen.dart';
import 'package:insafehands/screens/inspection/approve_inspection_screen.dart';
import 'package:insafehands/screens/inspection/create_inspection_screen.dart';
import 'package:insafehands/screens/inspection/inspection_screen.dart';
import 'package:insafehands/screens/module/create_module_screen.dart';
import 'package:insafehands/screens/near_miss/create_near_miss_screen.dart';
import 'package:insafehands/screens/module/module_screen.dart';
import 'package:insafehands/screens/module/module_view_screen.dart';
import 'package:insafehands/screens/safety_improvement/create_safety_improvement_screen.dart';
import 'package:insafehands/screens/safety_improvement/show_safety_improvement_screen.dart';
import 'package:insafehands/screens/notifications/notification_detail_screen.dart';
import 'package:insafehands/screens/notifications/notifications_screen.dart';
import 'package:insafehands/screens/profile/profile_screen.dart';
import 'package:insafehands/screens/reports/reports_screen.dart';
import 'package:insafehands/screens/sign_in/sign_in_screen.dart';
import 'package:insafehands/screens/splash/splash_screen.dart';
import 'package:insafehands/screens/toolbox_talk/create_toolbox_talk_screen.dart';
import 'package:insafehands/screens/walk_and_talk/create_walk_and_talk_screen.dart';
import 'package:insafehands/screens/work_permit/approve_work_permit_screen.dart';
import 'package:insafehands/screens/work_permit/create_work_permit_screen.dart';
import 'package:insafehands/widgets/role_access_gate.dart';

Widget _gatedCreate({
  required ModuleKind kind,
  required Map<String, dynamic>? initialItem,
  required Widget child,
}) {
  final isEdit = ProjectUsers.asInt(initialItem?['id']) > 0;
  final forceViewOnly = initialItem?['_viewOnly'] == true;
  final action = forceViewOnly
      ? RoleAccessAction.view
      : (isEdit ? RoleAccessAction.edit : RoleAccessAction.create);
  return RoleAccessGate(kind: kind, action: action, child: child);
}

Widget _gatedView({
  required ModuleKind kind,
  required Widget child,
}) {
  return RoleAccessGate(
    kind: kind,
    action: RoleAccessAction.view,
    child: child,
  );
}

GoRoute _moduleRoutes(ModuleKind kind) {
  return GoRoute(
    path: kind.listRoute,
    pageBuilder: (context, state) => NoTransitionPage(
      child: ModuleScreen(kind: kind),
    ),
    routes: [
      GoRoute(
        path: 'create',
        pageBuilder: (context, state) {
          final initialItem = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          if (kind == ModuleKind.workPermit) {
            return NoTransitionPage(
              child: _gatedCreate(
                kind: kind,
                initialItem: initialItem,
                child: CreateWorkPermitScreen(initialItem: initialItem),
              ),
            );
          }
          if (kind == ModuleKind.toolboxTalk) {
            return NoTransitionPage(
              child: _gatedCreate(
                kind: kind,
                initialItem: initialItem,
                child: CreateToolboxTalkScreen(initialItem: initialItem),
              ),
            );
          }
          if (kind == ModuleKind.walkAndTalk) {
            final extra = initialItem == null
                ? <String, dynamic>{}
                : Map<String, dynamic>.from(initialItem);
            final forceViewOnly = extra['_viewOnly'] == true;
            return NoTransitionPage(
              child: _gatedCreate(
                kind: kind,
                initialItem: extra,
                child: CreateWalkAndTalkScreen(
                  initialItem: initialItem,
                  forceViewOnly: forceViewOnly,
                ),
              ),
            );
          }
          if (kind == ModuleKind.fieldService) {
            return NoTransitionPage(
              child: _gatedCreate(
                kind: kind,
                initialItem: initialItem,
                child: CreateFieldServiceScreen(initialItem: initialItem),
              ),
            );
          }
          if (kind == ModuleKind.safetyImprovement) {
            return NoTransitionPage(
              child: _gatedCreate(
                kind: kind,
                initialItem: initialItem,
                child: CreateSafetyImprovementScreen(initialItem: initialItem),
              ),
            );
          }
          return NoTransitionPage(
            child: _gatedCreate(
              kind: kind,
              initialItem: initialItem,
              child: CreateModuleScreen(
                kind: kind,
                initialItem: initialItem,
              ),
            ),
          );
        },
      ),
        if (kind == ModuleKind.fieldService)
        GoRoute(
          path: 'create-loto',
          pageBuilder: (context, state) {
            final extra = state.extra is Map<String, dynamic>
                ? Map<String, dynamic>.from(state.extra as Map)
                : <String, dynamic>{};
            final forceViewOnly = extra['_viewOnly'] == true;
            final hasRecord = ProjectUsers.asInt(extra['id']) > 0;
            return NoTransitionPage(
              child: _gatedCreate(
                kind: kind,
                initialItem: extra,
                child: CreateLotoPermitScreen(
                  activity: hasRecord
                      ? LotoActivityArgs.fromMap(extra)
                      : (extra.isEmpty
                          ? null
                          : LotoActivityArgs.fromMap(extra)),
                  initialItem: hasRecord ? extra : null,
                  forceViewOnly: forceViewOnly,
                ),
              ),
            );
          },
        ),
      if (kind == ModuleKind.workPermit)
        GoRoute(
          path: 'approve/:id',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            final initialItem = state.extra is Map<String, dynamic>
                ? state.extra as Map<String, dynamic>
                : null;
            return NoTransitionPage(
              child: RoleAccessGate(
                kind: kind,
                action: RoleAccessAction.approveRejectClosure,
                child: ApproveWorkPermitScreen(
                  recordId: id,
                  initialItem: initialItem,
                ),
              ),
            );
          },
        ),
      GoRoute(
        path: 'view/:id',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          final initialItem = state.extra is Map<String, dynamic>
              ? Map<String, dynamic>.from(state.extra as Map)
              : <String, dynamic>{'id': id};
          initialItem['id'] = initialItem['id'] ?? id;
          if (kind == ModuleKind.walkAndTalk) {
            initialItem['_viewOnly'] = true;
            return NoTransitionPage(
              child: _gatedView(
                kind: kind,
                child: CreateWalkAndTalkScreen(
                  initialItem: initialItem,
                  forceViewOnly: true,
                ),
              ),
            );
          }
          if (kind == ModuleKind.safetyImprovement) {
            return NoTransitionPage(
              child: RoleAccessGate(
                kind: kind,
                action: RoleAccessAction.view,
                anyOf: const [
                  RoleAccessAction.view,
                  RoleAccessAction.edit,
                  RoleAccessAction.approveReject,
                ],
                child: ShowSafetyImprovementScreen(
                  recordId: id,
                  initialItem: initialItem,
                ),
              ),
            );
          }
          return NoTransitionPage(
            child: _gatedView(
              kind: kind,
              child: ModuleViewScreen(
                kind: kind,
                recordId: id,
                initialItem: initialItem,
              ),
            ),
          );
        },
      ),
    ],
  );
}

GoRouter createAppRouter(
  AuthProvider auth, {
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      if (!auth.initialized) return null;

      final loggingIn = state.matchedLocation == '/sign-in';
      final onSplash = state.matchedLocation == '/';

      if (!auth.isLoggedIn && !loggingIn && !onSplash) {
        return '/sign-in';
      }
      if (auth.isLoggedIn && (loggingIn || onSplash)) {
        return '/home/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => HomeShell(child: child),
        routes: [
          GoRoute(
            path: '/home/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/home/checklist',
            pageBuilder: (context, state) {
              final initialModule = ModuleKindChecklistQuery.fromChecklistQuery(
                state.uri.queryParameters['module'],
              );
              return NoTransitionPage(
                key: ValueKey(state.uri.toString()),
                child: ChecklistScreen(
                  key: ValueKey(
                    state.uri.queryParameters['module'] ?? 'default',
                  ),
                  initialModule: initialModule,
                ),
              );
            },
          ),
          GoRoute(
            path: '/home/incident',
            pageBuilder: (context, state) => NoTransitionPage(
              key: ValueKey(state.uri.toString()),
              child: const IncidentScreen(),
            ),
            routes: [
              GoRoute(
                path: 'create',
                pageBuilder: (context, state) {
                  final initialItem = state.extra is Map<String, dynamic>
                      ? state.extra as Map<String, dynamic>
                      : null;
                  return NoTransitionPage(
                    child: _gatedCreate(
                      kind: ModuleKind.nearMiss,
                      initialItem: initialItem,
                      child: CreateNearMissScreen(initialItem: initialItem),
                    ),
                  );
                },
              ),
              GoRoute(
                path: 'view/:id',
                pageBuilder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  final initialItem = state.extra is Map<String, dynamic>
                      ? state.extra as Map<String, dynamic>
                      : null;
                  return NoTransitionPage(
                    child: _gatedView(
                      kind: ModuleKind.nearMiss,
                      child: ModuleViewScreen(
                        kind: ModuleKind.nearMiss,
                        recordId: id,
                        initialItem: initialItem,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: '/home/inspections',
            pageBuilder: (context, state) => NoTransitionPage(
              key: ValueKey(state.uri.toString()),
              child: const InspectionScreen(),
            ),
            routes: [
              GoRoute(
                path: 'create',
                pageBuilder: (context, state) {
                  final initialItem = state.extra is Map<String, dynamic>
                      ? state.extra as Map<String, dynamic>
                      : null;
                  return NoTransitionPage(
                    child: _gatedCreate(
                      kind: ModuleKind.inspection,
                      initialItem: initialItem,
                      child: CreateInspectionScreen(initialItem: initialItem),
                    ),
                  );
                },
              ),
              GoRoute(
                path: 'approve/:id',
                pageBuilder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  final initialItem = state.extra is Map<String, dynamic>
                      ? state.extra as Map<String, dynamic>
                      : null;
                  return NoTransitionPage(
                    child: RoleAccessGate(
                      kind: ModuleKind.inspection,
                      action: RoleAccessAction.approveReject,
                      child: ApproveInspectionScreen(
                        recordId: id,
                        initialItem: initialItem,
                      ),
                    ),
                  );
                },
              ),
              GoRoute(
                path: 'view/:id',
                pageBuilder: (context, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  final initialItem = state.extra is Map<String, dynamic>
                      ? state.extra as Map<String, dynamic>
                      : null;
                  return NoTransitionPage(
                    child: _gatedView(
                      kind: ModuleKind.inspection,
                      child: ModuleViewScreen(
                        kind: ModuleKind.inspection,
                        recordId: id,
                        initialItem: initialItem,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          _moduleRoutes(ModuleKind.suggestion),
          _moduleRoutes(ModuleKind.toolboxTalk),
          _moduleRoutes(ModuleKind.workPermit),
          _moduleRoutes(ModuleKind.walkAndTalk),
          _moduleRoutes(ModuleKind.fieldService),
          _moduleRoutes(ModuleKind.safetyImprovement),
          GoRoute(
            path: '/home/profile',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProfileScreen(),
            ),
          ),
          GoRoute(
            path: '/home/notifications',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: NotificationsScreen(),
            ),
            routes: [
              GoRoute(
                path: 'detail',
                pageBuilder: (context, state) {
                  final item = state.extra is Map<String, dynamic>
                      ? state.extra as Map<String, dynamic>
                      : <String, dynamic>{};
                  return NoTransitionPage(
                    child: NotificationDetailScreen(item: item),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: '/home/reports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReportsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}
