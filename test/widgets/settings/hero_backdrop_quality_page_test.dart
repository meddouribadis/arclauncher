import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/hero_backdrop_quality_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets("selecting a quality level persists it and moves the radio", (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sharedPreferences = await SharedPreferences.getInstance();
    final settingsService = SettingsService(sharedPreferences);

    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settingsService,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: HeroBackdropQualityPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Balanced is the default and marked selected.
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.text("Balanced (recommended)"), findsOneWidget);

    await tester.tap(find.text("Full"));
    await tester.pumpAndSettle();
    expect(settingsService.heroBackdropScale, 1.0);
    expect(sharedPreferences.getDouble("hero_backdrop_scale"), 1.0);

    await tester.tap(find.text("Performance"));
    await tester.pumpAndSettle();
    expect(settingsService.heroBackdropScale, 0.25);

    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
  });
}
