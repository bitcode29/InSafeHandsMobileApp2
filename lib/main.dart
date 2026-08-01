import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:insafehands/router/app_router.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notifications = NotificationProvider();
  final auth = AuthProvider(notificationProvider: notifications);
  await auth.bootstrap();
  if (auth.user != null) {
    await notifications.load(auth.user!.id);
  }

  runApp(InSafeHandsApp(auth: auth, notifications: notifications));
}

class InSafeHandsApp extends StatefulWidget {
  const InSafeHandsApp({
    super.key,
    required this.auth,
    required this.notifications,
  });

  final AuthProvider auth;
  final NotificationProvider notifications;

  @override
  State<InSafeHandsApp> createState() => _InSafeHandsAppState();
}

class _InSafeHandsAppState extends State<InSafeHandsApp> {
  late final GoRouter _router = createAppRouter(widget.auth);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.auth),
        ChangeNotifierProvider.value(value: widget.notifications),
      ],
      child: MaterialApp.router(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        scaffoldMessengerKey: AppSnack.messengerKey,
        routerConfig: _router,
        builder: (context, child) {
          // Scale all text to screen width across every page.
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: AppTypography.scalerOf(context),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
