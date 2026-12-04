import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/clock_service.dart';
import 'package:arclauncher/widgets/calendar_details_dialog.dart';
import 'package:arclauncher/widgets/header_panel_dialog.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Theme of the app (FLauncherApp) as far as the panel uses it.
ThemeData arcTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF6750A4),
    brightness: Brightness.dark,
    primary: const Color(0xFF6750A4),
    secondary: const Color(0xFF6750A4),
    surface: const Color(0xFF1E1E1E),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
  ),
  typography: Typography.material2018(),
);

/// The panel itself: the Dialog widget spans the route area, the FittedBox
/// is the panel.
Finder panelOf(Type dialog) =>
    find.descendant(of: find.byType(dialog), matching: find.byType(FittedBox));

void main() {
  const monday = DateTime.monday;
  const spanish = Locale('es');

  group('monthWeeks', () {
    test('December 2026 from Monday: the first week starts on Tuesday', () {
      final weeks = monthWeeks(DateTime(2026, 12, 17), firstDayOfWeek: monday);

      expect(weeks.first, [null, 1, 2, 3, 4, 5, 6]);
      expect(weeks.last, [28, 29, 30, 31, null, null, null]);
      expect([
        for (final week in weeks) ...week.whereType<int>(),
      ], List.generate(31, (i) => i + 1));
    });

    test('the first day of the week moves the whole grid', () {
      final sunday = monthWeeks(
        DateTime(2026, 12),
        firstDayOfWeek: DateTime.sunday,
      );
      final saturday = monthWeeks(
        DateTime(2026, 12),
        firstDayOfWeek: DateTime.saturday,
      );

      // 1 December 2026 is a Tuesday.
      expect(sunday.first, [null, null, 1, 2, 3, 4, 5]);
      expect(saturday.first, [null, null, null, 1, 2, 3, 4]);
    });

    test('February: 29 days in a leap year, 28 in a common one', () {
      List<int> days(int year) => [
        for (final week in monthWeeks(
          DateTime(year, 2),
          firstDayOfWeek: monday,
        ))
          ...week.whereType<int>(),
      ];

      expect(days(2024), List.generate(29, (i) => i + 1));
      expect(days(2026), List.generate(28, (i) => i + 1));
    });

    test('every month: 4 to 6 weeks of 7 cells, days 1…N in order', () {
      for (var year = 2024; year <= 2030; year++) {
        for (var month = 1; month <= 12; month++) {
          for (final first in [monday, DateTime.saturday, DateTime.sunday]) {
            final reason = '$year-$month from $first';
            final weeks = monthWeeks(
              DateTime(year, month),
              firstDayOfWeek: first,
            );
            final cells = [for (final week in weeks) ...week];
            final days = cells.whereType<int>().toList();

            expect(weeks.length, inInclusiveRange(4, 6), reason: reason);
            expect(
              weeks.every((week) => week.length == 7),
              isTrue,
              reason: reason,
            );
            expect(
              days,
              List.generate(DateTime(year, month + 1, 0).day, (i) => i + 1),
              reason: reason,
            );
            // Days outside the month are only at the ends of the grid.
            expect(
              cells.sublist(cells.indexOf(1), cells.indexOf(days.last) + 1),
              days,
              reason: reason,
            );
          }
        }
      }
    });
  });

  group('CalendarDetailsDialog', () {
    Future<void> open(
      WidgetTester tester, {
      DateTime? now,
      Locale? locale,
      Size size = const Size(1920, 1080),
      ThemeData? theme,
      ClockService? clock,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = MaterialApp(
        // A new app per call: a dialog opened before does not survive.
        key: UniqueKey(),
        theme: theme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => CalendarDetailsDialog(now: now),
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.pumpWidget(
        clock == null
            ? app
            : ChangeNotifierProvider<ClockService>.value(
                value: clock,
                child: app,
              ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Finder day(int number) => find.text('$number');

    /// Centre line of every row of day numbers.
    Set<double> dayRows(WidgetTester tester) => {
      for (final element in tester.elementList(
        find.descendant(
          of: find.byType(CalendarDetailsDialog),
          matching: find.byType(Text),
        ),
      ))
        if (int.tryParse((element.widget as Text).data ?? '') != null)
          tester.getCenter(find.byWidget(element.widget)).dy,
    };

    testWidgets('Spanish: month name, week from Monday, every day once', (
      tester,
    ) async {
      await open(tester, now: DateTime(2026, 12, 17), locale: spanish);

      expect(find.text('Calendario'), findsOneWidget);
      expect(find.text('Diciembre de 2026'), findsOneWidget);
      final weekDays = [
        for (final name in ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'])
          tester.getCenter(find.text(name)),
      ];
      expect({for (final center in weekDays) center.dy}, hasLength(1));
      final xs = [for (final center in weekDays) center.dx];
      expect(xs, orderedEquals([...xs]..sort()));
      for (var number = 1; number <= 31; number++) {
        expect(day(number), findsOneWidget);
      }
    });

    testWidgets('the first day of the month sits under its weekday', (
      tester,
    ) async {
      // 1 December 2026 is a Tuesday.
      await open(tester, now: DateTime(2026, 12, 17), locale: spanish);
      expect(
        tester.getCenter(day(1)).dx,
        tester.getCenter(find.text('Mar')).dx,
      );
      expect(
        tester.getCenter(day(31)).dx,
        tester.getCenter(find.text('Jue')).dx,
      );
      expect(tester.getCenter(day(1)).dy, tester.getCenter(day(6)).dy);

      // English weeks start on Sunday.
      await open(tester, now: DateTime(2026, 12, 17));
      expect(find.text('December 2026'), findsOneWidget);
      final xs = [
        for (final name in ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'])
          tester.getCenter(find.text(name)).dx,
      ];
      expect(xs, orderedEquals([...xs]..sort()));
      expect(
        tester.getCenter(day(1)).dx,
        tester.getCenter(find.text('Tue')).dx,
      );
    });

    testWidgets('today is highlighted, the other days are not', (tester) async {
      await open(tester, now: DateTime(2026, 12, 17), locale: spanish);
      final scheme = Theme.of(
        tester.element(find.byType(CalendarDetailsDialog)),
      ).colorScheme;

      final today = find.byKey(const Key('calendar_today'));
      expect(today, findsOneWidget);
      expect(find.descendant(of: today, matching: day(17)), findsOneWidget);
      final circle =
          tester.widget<Container>(today).decoration as BoxDecoration;
      expect(circle.color, scheme.primary);
      expect(circle.shape, BoxShape.circle);
      final text = tester.widget<Text>(
        find.descendant(of: today, matching: find.byType(Text)),
      );
      expect(text.style?.color, scheme.onPrimary);
      expect(text.style?.fontWeight, FontWeight.w700);
      final other = tester.widget<Text>(day(16)).style!;
      expect(other.color, isNot(scheme.onPrimary));
      expect(other.fontWeight, isNot(FontWeight.w700));
    });

    testWidgets('February of a leap year has 29 days', (tester) async {
      await open(tester, now: DateTime(2024, 2, 10), locale: spanish);
      expect(find.text('Febrero de 2024'), findsOneWidget);
      expect(day(29), findsOneWidget);

      await open(tester, now: DateTime(2026, 2, 10), locale: spanish);
      expect(find.text('Febrero de 2026'), findsOneWidget);
      expect(day(29), findsNothing);
      expect(day(28), findsOneWidget);
    });

    testWidgets('the weeks share the body: no empty row, same panel size', (
      tester,
    ) async {
      // February 2026 needs 5 weeks from Monday, August 2026 needs 6.
      await open(
        tester,
        now: DateTime(2026, 2, 10),
        locale: spanish,
        size: const Size(960, 540),
      );
      final february = dayRows(tester).toList()..sort();
      final fiveWeeks = tester.getRect(panelOf(CalendarDetailsDialog));

      await open(
        tester,
        now: DateTime(2026, 8, 10),
        locale: spanish,
        size: const Size(960, 540),
      );
      final august = dayRows(tester).toList()..sort();
      final sixWeeks = tester.getRect(panelOf(CalendarDetailsDialog));

      expect(february, hasLength(5));
      expect(august, hasLength(6));
      expect(sixWeeks, fiveWeeks);
      List<double> pitches(List<double> rows) => [
        for (var i = 1; i < rows.length; i++) rows[i] - rows[i - 1],
      ];
      // Inside a month the weeks are evenly spaced.
      for (final rows in [february, august]) {
        for (final pitch in pitches(rows)) {
          expect(pitch, closeTo(pitches(rows).first, 0.01));
        }
      }
      expect(pitches(february).first, greaterThan(pitches(august).first));
      // The last week ends at the bottom of the body: 6 px above 'Close'.
      final close = tester.getRect(
        find.descendant(
          of: find.byType(CalendarDetailsDialog),
          matching: find.byType(TextButton),
        ),
      );
      for (final rows in [february, august]) {
        expect(
          rows.last + pitches(rows).first / 2,
          closeTo(close.top - 6, 0.5),
        );
      }
    });

    testWidgets('large text: the month name does not run into the week days', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        now: DateTime(2026, 8, 10),
        locale: spanish,
        size: const Size(960, 540),
        theme: arcTheme(),
      );

      expect(tester.takeException(), isNull);
      final month = tester.getRect(find.text('Agosto de 2026'));
      final weekDays = tester.getRect(find.text('Lun'));
      expect(month.bottom, lessThanOrEqualTo(weekDays.top));
      final close = tester.getRect(
        find.descendant(
          of: find.byType(CalendarDetailsDialog),
          matching: find.byType(TextButton),
        ),
      );
      expect(
        tester.getRect(find.byKey(const Key('calendar_today'))).bottom,
        lessThanOrEqualTo(close.top),
      );
      expect(dayRows(tester), hasLength(6));
    });

    testWidgets("'Close' is focused on open; OK closes", (tester) async {
      await open(tester, now: DateTime(2026, 12, 17), locale: spanish);
      final closeElement = find
          .descendant(
            of: find.byType(CalendarDetailsDialog),
            matching: find.byType(TextButton),
          )
          .evaluate()
          .single;
      expect(
        FocusManager.instance.primaryFocus!.context!
            .findAncestorWidgetOfExactType<TextButton>(),
        same(closeElement.widget),
        reason: 'primary focus sits inside the Close button',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();

      expect(find.byType(CalendarDetailsDialog), findsNothing);
    });

    testWidgets('BACK closes the panel', (tester) async {
      await open(tester, now: DateTime(2026, 12, 17), locale: spanish);
      expect(find.byType(CalendarDetailsDialog), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(CalendarDetailsDialog), findsNothing);
    });

    testWidgets('today comes from the clock service and follows it', (
      tester,
    ) async {
      var systemNow = DateTime(2026, 12, 17, 23, 58);
      late ClockService clock;
      withClock(Clock(() => systemNow), () => clock = ClockService());
      addTearDown(clock.dispose);

      await open(tester, locale: spanish, clock: clock);
      expect(find.text('Diciembre de 2026'), findsOneWidget);
      Finder highlightedDay(int number) => find.descendant(
        of: find.byKey(const Key('calendar_today')),
        matching: day(number),
      );
      expect(highlightedDay(17), findsOneWidget);

      // Midnight: the calendar follows the clock service.
      systemNow = DateTime(2026, 12, 18, 0, 1);
      withClock(Clock(() => systemNow), clock.refresh);
      await tester.pump();

      expect(highlightedDay(18), findsOneWidget);
      expect(day(18), findsOneWidget);
    });

    // Logical sizes (px / density) of a 1080p TV: the tightest one is density
    // 2 (960x540).
    for (final (sizeName, size) in const [
      ('960x540', Size(960, 540)),
      ('1280x720', Size(1280, 720)),
      ('1920x1080', Size(1920, 1080)),
    ]) {
      testWidgets('fits $sizeName without overflow or scrolling', (
        tester,
      ) async {
        await open(
          tester,
          now: DateTime(2026, 8, 10),
          locale: spanish,
          size: size,
          theme: arcTheme(),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(Scrollable), findsNothing);
        final rect = tester.getRect(panelOf(CalendarDetailsDialog));
        expect(rect.top, greaterThanOrEqualTo(kToolbarHeight));
        expect(rect.bottom, lessThanOrEqualTo(size.height));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
        expect(
          FocusManager.instance.primaryFocus!.context!
              .findAncestorWidgetOfExactType<TextButton>(),
          isNotNull,
        );
      });
    }

    testWidgets('the calendar is a header panel of the standard size', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: arcTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const HeaderPanelDialog(
                      title: 'Panel',
                      columns: HeaderPanel.fullColumns,
                      body: HeaderPanelBody(child: SizedBox(height: 120)),
                    ),
                  ),
                  child: const Text('panel'),
                ),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) =>
                        CalendarDetailsDialog(now: DateTime(2026, 12, 17)),
                  ),
                  child: const Text('calendar'),
                ),
              ],
            ),
          ),
        ),
      );

      // A short body is still the standard height: two panels of the header
      // have one rectangle, one takes the place of another without a jump.
      await tester.tap(find.text('panel'));
      await tester.pumpAndSettle();
      final panel = tester.getRect(panelOf(HeaderPanelDialog));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('calendar'));
      await tester.pumpAndSettle();
      final calendar = tester.getRect(panelOf(CalendarDetailsDialog));

      expect(calendar, panel);
      expect(calendar.height, greaterThan(kToolbarHeight));
      expect(
        calendar.width,
        HeaderPanel.bodyWidth(HeaderPanel.fullColumns) +
            HeaderPanel.padding * 2,
      );
    });
  });
}
