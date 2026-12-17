import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/config/app_info.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/theme/widgets/app_launch_splash.dart';

void main() {
  testWidgets('AppLaunchSplash renders light and dark icons, backdrop, and version',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const AppLaunchSplash(),
      ),
    );
    await tester.pump();

    expect(find.text(AppInfo.appName), findsOneWidget);
    expect(find.text(AppInfo.versionLabel), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    final lightImg = tester.widget<Image>(find.byType(Image));
    expect(
      (lightImg.image as AssetImage).assetName,
      'assets/images/icon-light.jpeg',
    );
    final lightMat = tester.widget<Material>(
      find.descendant(
        of: find.byType(AppLaunchSplash),
        matching: find.byType(Material),
      ),
    );
    expect(lightMat.color, AppLaunchSplash.lightBackground);

    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('dark'),
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const AppLaunchSplash(),
      ),
    );
    await tester.pump();

    final darkImg = tester.widget<Image>(find.byType(Image));
    expect(
      (darkImg.image as AssetImage).assetName,
      'assets/images/icon-dark.jpeg',
    );
    final darkMat = tester.widget<Material>(
      find.descendant(
        of: find.byType(AppLaunchSplash),
        matching: find.byType(Material),
      ),
    );
    expect(darkMat.color, AppLaunchSplash.darkBackground);
  });
}
