import 'package:arclauncher/flauncher_channel.dart';
import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/clock_service.dart';
import 'package:arclauncher/providers/launcher_state.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/app_bar_focus_ring.dart';
import 'package:arclauncher/widgets/calendar_details_dialog.dart';
import 'package:arclauncher/widgets/focus_aware_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SettingsService settings;
  late GlobalKey<FocusAwareAppBarState> appBar;

  Finder dateTile() => find.byKey(const Key('statusbar_date'));
  Finder dateRing() =>
      find.ancestor(of: dateTile(), matching: find.byType(AppBarFocusRing));
  bool dateFocused(WidgetTester tester) =>
      tester.widget<AppBarFocusRing>(dateRing()).focusNode!.hasFocus;
  Finder calendar() => find.byType(CalendarDetailsDialog);

  Future<void> pump(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'show_date_in_status_bar': true,
      'show_time_in_status_bar': true,
      'show_network_indicator_in_status_bar': false,
      'show_wifi_widget_in_status_bar': false,
      ...prefs,
    });
    settings = SettingsService(
      (await tester.runAsync(SharedPreferences.getInstance))!,
    );
    appBar = GlobalKey<FocusAwareAppBarState>();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<ClockService>.value(value: ClockService()),
          ChangeNotifierProvider<LauncherState>.value(value: LauncherState()),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            appBar: FocusAwareAppBar(key: appBar),
            body: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The remote: focus the gear, then RIGHT along the header.
  Future<void> fromGear(WidgetTester tester) async {
    appBar.currentState!.focusSettings();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  testWidgets('the date is a focus ring of the header', (tester) async {
    await pump(tester);

    expect(dateTile(), findsOneWidget);
    expect(dateRing(), findsOneWidget);
    expect(
      tester.widget<AppBarFocusRing>(dateRing()).semanticLabel,
      'Calendar',
    );
    expect(
      tester.getCenter(dateTile()).dy,
      closeTo(tester.getCenter(find.byIcon(Icons.settings_outlined)).dy, 1),
    );
  });

  testWidgets('the date is one RIGHT from the gear; LEFT returns to the gear', (
    tester,
  ) async {
    await pump(tester);
    expect(dateFocused(tester), isFalse);

    appBar.currentState!.focusSettings();
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(dateFocused(tester), isTrue);

    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(dateFocused(tester), isFalse);
    expect(
      tester
          .widget<AppBarFocusRing>(
            find.ancestor(
              of: find.byIcon(Icons.settings_outlined),
              matching: find.byType(AppBarFocusRing),
            ),
          )
          .focusNode!
          .hasFocus,
      isTrue,
    );
  });

  testWidgets(
    'OK on the date opens the calendar; OK closes it; focus is back on the '
    'date',
    (tester) async {
      await pump(tester);
      await fromGear(tester);
      expect(dateFocused(tester), isTrue);
      expect(calendar(), findsNothing);

      await press(tester, LogicalKeyboardKey.select);

      expect(calendar(), findsOneWidget);
      expect(find.text('Calendar'), findsOneWidget);
      // 'Close' is focused on open.
      expect(
        FocusManager.instance.primaryFocus!.context!
            .findAncestorWidgetOfExactType<TextButton>(),
        isNotNull,
      );

      await press(tester, LogicalKeyboardKey.select);

      expect(calendar(), findsNothing);
      expect(dateFocused(tester), isTrue);
    },
  );

  testWidgets('BACK closes the calendar; focus is back on the date', (
    tester,
  ) async {
    await pump(tester);
    await fromGear(tester);
    await press(tester, LogicalKeyboardKey.select);
    expect(calendar(), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(calendar(), findsNothing);
    expect(dateFocused(tester), isTrue);
  });

  testWidgets('HOME closes the calendar opened from the header', (
    tester,
  ) async {
    await pump(tester);
    // What FLauncher does on HOME: everything opened above the home page is
    // closed in the root navigator.
    FLauncherChannel.setHomePressedHandler(
      () => Navigator.of(
        tester.element(find.byType(FocusAwareAppBar)),
        rootNavigator: true,
      ).popUntil((route) => route.isFirst),
    );
    addTearDown(() => FLauncherChannel.setHomePressedHandler(null));
    await fromGear(tester);
    await press(tester, LogicalKeyboardKey.select);
    expect(calendar(), findsOneWidget);
    // The calendar is a route of the root navigator, where HOME closes it.
    expect(
      Navigator.of(tester.element(calendar()), rootNavigator: true).canPop(),
      isTrue,
    );

    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'me.efesser.flauncher/method',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('homePressed'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();

    expect(calendar(), findsNothing);
    // The focus is not left in the closed panel. (After HOME FLauncher moves
    // it on: to the first card of the page, when there is one.)
    expect(
      FocusManager.instance.primaryFocus!.context!
          .findAncestorWidgetOfExactType<CalendarDetailsDialog>(),
      isNull,
    );
  });

  testWidgets('the visible gap between the date and the clock stays 16 px', (
    tester,
  ) async {
    await pump(tester);

    final date = tester.getRect(dateTile());
    final clock = tester.getRect(find.byKey(const Key('statusbar_clock')));

    expect(clock.left - date.right, moreOrLessEquals(16, epsilon: 0.5));
  });

  testWidgets('date switch off: no date tile and no calendar', (tester) async {
    await pump(tester, prefs: {'show_date_in_status_bar': false});

    expect(dateTile(), findsNothing);
    expect(calendar(), findsNothing);
    // The gear is the only focus ring left.
    expect(find.byType(AppBarFocusRing), findsOneWidget);

    await settings.setShowDateInStatusBar(true);
    await tester.pumpAndSettle();
    expect(dateTile(), findsOneWidget);
  });
}
