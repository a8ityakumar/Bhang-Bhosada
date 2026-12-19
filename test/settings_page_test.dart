import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/core/config/app_settings_controller.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/features/settings/views/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AppSettingsController.instance.resetForTesting();
  });

  testWidgets(
      'SettingsPage toggles frosted glass, updates blur intensity, switches theme, and exposes account actions',
      (WidgetTester tester) async {
    var loggedOut = false;
    var deleted = false;
    bool? lastPresence;

    final controller = AppSettingsController.instance;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: SettingsPage(
          settingsController: controller,
          showOnlineStatus: true,
          onToggleOnlineStatus: (val) async {
            lastPresence = val;
            return true;
          },
          onLogOut: () => loggedOut = true,
          onDeleteAccount: () => deleted = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Frosted glass effect'), findsOneWidget);
    expect(controller.effectiveSigma(16), 16);

    // Drag intensity slider to max (2.0)
    final slider = find.byType(Slider);
    expect(slider, findsOneWidget);
    await tester.drag(slider, const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(controller.frostedIntensity, greaterThan(1.0));
    expect(controller.effectiveSigma(16), greaterThan(16));

    // Toggle frosted glass OFF -> effectiveSigma becomes 0
    await tester.tap(find.text('Frosted glass effect'));
    await tester.pumpAndSettle();
    expect(controller.frostedEnabled, isFalse);
    expect(controller.effectiveSigma(16), 0);

    // Switch theme to Light
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.light);

    // Scroll to Privacy & Account sections
    await tester.scrollUntilVisible(
      find.text('Delete Account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show online & last seen'));
    await tester.pumpAndSettle();
    expect(lastPresence, isFalse);

    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(loggedOut, isTrue);

    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });
}
