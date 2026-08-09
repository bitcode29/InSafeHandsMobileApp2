import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:insafehands/config/api_environment.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/main.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiEnvironment.instance.load();
  });

  testWidgets('InSafeHands app boots to splash', (tester) async {
    final notifications = NotificationProvider();
    final roleAccess = RoleAccessProvider();
    final auth = AuthProvider(
      notificationProvider: notifications,
      roleAccessProvider: roleAccess,
    );
    await auth.bootstrap();

    await tester.pumpWidget(
      InSafeHandsApp(
        auth: auth,
        notifications: notifications,
        roleAccess: roleAccess,
      ),
    );
    await tester.pump();

    expect(find.byType(Image), findsOneWidget);
    expect(AppConfig.appName, 'InSafeHands');
    expect(ApiEnvironment.instance.useProductionApi, isTrue);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
