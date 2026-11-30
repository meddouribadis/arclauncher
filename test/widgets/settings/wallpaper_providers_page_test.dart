import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/wallpaper_providers_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mockProviders(List<Map<String, Object>> providers) {
    const channel = MethodChannel('me.efesser.flauncher/method');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getWallpaperProviders') {
        return providers;
      }
      return null;
    });
  }

  tearDown(() {
    const channel = MethodChannel('me.efesser.flauncher/method');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> pumpPage(WidgetTester tester, SettingsService settingsService) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settingsService,
        builder: (_, __) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: WallpaperProvidersPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("shows the none option and the empty message when no provider is installed", (tester) async {
    SharedPreferences.setMockInitialValues({});
    mockProviders([]);

    await pumpPage(tester, SettingsService(await SharedPreferences.getInstance()));

    expect(find.text("None"), findsOneWidget);
    expect(find.text("No wallpaper plugins installed"), findsOneWidget);
  });

  testWidgets("lists installed providers and persists the selection", (tester) async {
    SharedPreferences.setMockInitialValues({});
    mockProviders([
      {
        'packageName': 'com.neilturner.aerialviews',
        'name': 'Aerial Views',
        'uuid': 'aerial-views-uuid',
        'apiVersion': 1,
        'settingsActivity': '.SettingsActivity',
      },
    ]);

    final settingsService = SettingsService(await SharedPreferences.getInstance());
    await pumpPage(tester, settingsService);

    expect(find.text("Aerial Views"), findsOneWidget);

    await tester.tap(find.text("Aerial Views"));
    await tester.pumpAndSettle();

    expect(settingsService.wallpaperProviderUuid, "aerial-views-uuid");

    await tester.tap(find.text("None"));
    await tester.pumpAndSettle();

    expect(settingsService.wallpaperProviderUuid, isNull);
  });

  testWidgets("shows the provider settings entry only with a selection and opens it", (tester) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('me.efesser.flauncher/method');
    final opened = <String?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getWallpaperProviders') {
        return [
          {
            'packageName': 'com.neilturner.aerialviews',
            'name': 'Aerial Views',
            'uuid': 'aerial-views-uuid',
            'apiVersion': 1,
            'settingsActivity': '.SettingsActivity',
          },
        ];
      }
      if (call.method == 'openWallpaperProviderSettings') {
        opened.add(call.arguments as String?);
        return true;
      }
      return null;
    });

    final settingsService = SettingsService(await SharedPreferences.getInstance());
    await pumpPage(tester, settingsService);

    expect(find.text("Provider settings"), findsNothing);

    await tester.tap(find.text("Aerial Views"));
    await tester.pumpAndSettle();

    expect(find.text("Provider settings"), findsOneWidget);

    await tester.tap(find.text("Provider settings"));
    await tester.pumpAndSettle();

    expect(opened, ["aerial-views-uuid"]);
  });
}
