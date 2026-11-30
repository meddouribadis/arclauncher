import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/wallpaper_hour_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpPage(WidgetTester tester, SettingsService settingsService, WallpaperDayNight section) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settingsService,
        builder: (_, __) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: WallpaperHourPage(section: section)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("day page lists all hours and marks the configured one", (tester) async {
    final settingsService = SettingsService(await SharedPreferences.getInstance());
    await settingsService.setTimeBasedDayStartHour(8);

    await pumpPage(tester, settingsService, WallpaperDayNight.day);

    expect(find.text("Day starts at"), findsOneWidget);
    expect(find.text("08:00"), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
  });

  testWidgets("selecting an hour on the night page persists it", (tester) async {
    final settingsService = SettingsService(await SharedPreferences.getInstance());

    await pumpPage(tester, settingsService, WallpaperDayNight.night);

    expect(find.text("Night starts at"), findsOneWidget);

    await tester.scrollUntilVisible(find.text("20:00"), 200);
    await tester.tap(find.text("20:00"));
    await tester.pumpAndSettle();

    expect(settingsService.timeBasedNightStartHour, 20);
    expect(settingsService.timeBasedDayStartHour, 6);
  });
}
