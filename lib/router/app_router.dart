import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/screens/checklist/checklist_screen.dart';
import 'package:insafehands/screens/dashboard/dashboard_screen.dart';
import 'package:insafehands/screens/home/home_shell.dart';
import 'package:insafehands/screens/incident/incident_screen.dart';
import 'package:insafehands/screens/inspection/inspection_screen.dart';
import 'package:insafehands/screens/module/create_module_screen.dart';
import 'package:insafehands/screens/module/module_screen.dart';
import 'package:insafehands/screens/module/module_view_screen.dart';
import 'package:insafehands/screens/notifications/notifications_screen.dart';
import 'package:insafehands/screens/profile/profile_screen.dart';
import 'package:insafehands/screens/reports/reports_screen.dart';
import 'package:insafehands/screens/sign_in/sign_in_screen.dart';
import 'package:insafehands/screens/splash/splash_screen.dart';
import 'package:insafehands/screens/toolbox_talk/create_toolbox_talk_screen.dart';
import 'package:insafehands/screens/work_permit/create_work_permit_screen.dart';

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
              child: CreateWorkPermitScreen(initialItem: initialItem),
            );
          }
          if (kind == ModuleKind.toolboxTalk) {
            return NoTransitionPage(
              child: CreateToolboxTalkScreen(initialItem: initialItem),
            );
          }
          return NoTransitionPage(
            child: CreateModuleScreen(
              kind: kind,
              initialItem: initialItem,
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
            child: ModuleViewScreen(
              kind: kind,
              recordId: id,
              initialItem: initialItem,
            ),
          );
        },
      ),
    ],
  );
}

GoRouter createAppRouter(AuthProvider auth) {
  return GoRouter(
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
            pageBuilder: (context, state) => const NoTransitionPage(
              child: IncidentScreen(),
            ),
            routes: [
              GoRoute(
                path: 'create',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: CreateModuleScreen(kind: ModuleKind.nearMiss),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/home/inspections',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: InspectionScreen(),
            ),
            routes: [
              GoRoute(
                path: 'create',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: CreateModuleScreen(kind: ModuleKind.inspection),
                ),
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
