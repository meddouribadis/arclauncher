import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/openverse_slideshow_panel_page.dart';
import 'package:arclauncher/widgets/settings/reddit_wallpaper_panel_page.dart';
import 'package:arclauncher/widgets/settings/unsplash_slideshow_panel_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_providers_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_sources_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SettingsService settingsService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final sharedPreferences = await SharedPreferences.getInstance();
    settingsService = SettingsService(sharedPreferences);
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settingsService,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routes: {
            UnsplashSlideshowPanelPage.routeName: (_) => const Scaffold(key: Key("unsplash_panel")),
            OpenverseSlideshowPanelPage.routeName: (_) => const Scaffold(key: Key("openverse_panel")),
            RedditWallpaperPanelPage.routeName: (_) => const Scaffold(key: Key("reddit_panel")),
            WallpaperProvidersPage.routeName: (_) => const Scaffold(key: Key("providers_panel")),
          },
          home: const Scaffold(body: WallpaperSourcesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("lists all dynamic sources with radio selection state", (tester) async {
    await settingsService.setRedditWallpaperEnabled(true);
    await pumpPage(tester);

    expect(find.text("Dynamic sources"), findsOneWidget);
    expect(find.text("Unsplash slideshow"), findsOneWidget);
    expect(find.text("Openverse slideshow"), findsOneWidget);
    expect(find.text("Reddit wallpaper"), findsOneWidget);
    expect(find.text("Wallpaper plugins"), findsOneWidget);

    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(3));
  });

  testWidgets("selecting a source disables the others and opens its panel", (tester) async {
    await settingsService.setRedditWallpaperEnabled(true);
    await pumpPage(tester);

    await tester.tap(find.text("Openverse slideshow"));
    await tester.pumpAndSettle();

    expect(settingsService.openverseSlideshowEnabled, isTrue);
    expect(settingsService.redditWallpaperEnabled, isFalse);
    expect(settingsService.unsplashSlideshowEnabled, isFalse);
    expect(settingsService.wallpaperProviderUuid, isNull);
    expect(find.byKey(const Key("openverse_panel")), findsOneWidget);
  });

  testWidgets("the plugin tile only navigates", (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text("Wallpaper plugins"));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("providers_panel")), findsOneWidget);
    expect(settingsService.unsplashSlideshowEnabled, isFalse);
  });
}
