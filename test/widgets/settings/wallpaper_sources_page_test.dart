import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/wallpaper_sources_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../../mocks.mocks.dart';

void main() {
  testWidgets("lists all dynamic sources and marks the active one", (tester) async {
    final settingsService = MockSettingsService();
    when(settingsService.unsplashSlideshowEnabled).thenReturn(true);
    when(settingsService.openverseSlideshowEnabled).thenReturn(false);
    when(settingsService.redditWallpaperEnabled).thenReturn(false);
    when(settingsService.wallpaperProviderUuid).thenReturn(null);

    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settingsService,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: WallpaperSourcesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Dynamic sources"), findsOneWidget);
    expect(find.text("Unsplash slideshow"), findsOneWidget);
    expect(find.text("Openverse slideshow"), findsOneWidget);
    expect(find.text("Reddit wallpaper"), findsOneWidget);
    expect(find.text("Wallpaper plugins"), findsOneWidget);

    // Only the enabled source carries the "Active" subtitle — with a single
    // source enabled, exactly one Active label can only belong to that tile.
    expect(find.text("Active"), findsOneWidget);
  });
}
