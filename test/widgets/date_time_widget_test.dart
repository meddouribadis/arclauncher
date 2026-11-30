import 'package:arclauncher/providers/clock_service.dart';
import 'package:arclauncher/widgets/date_time_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets("displays the clock service time and updates on each tick", (tester) async {
    final clockService = ClockService();
    addTearDown(clockService.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ClockService>.value(
        value: clockService,
        builder: (_, __) => MaterialApp(
          home: Scaffold(body: DateTimeWidget('HH:mm:ss')),
        ),
      ),
    );

    final initial = DateFormat('HH:mm:ss').format(clockService.now);
    expect(find.text(initial), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));

    final later = DateFormat('HH:mm:ss').format(clockService.now);
    expect(find.text(later), findsOneWidget);
    expect(later, isNot(initial));
  });

  testWidgets("updates within a frame when the clock is refreshed", (tester) async {
    final clockService = ClockService();
    addTearDown(clockService.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ClockService>.value(
        value: clockService,
        builder: (_, __) => MaterialApp(
          home: Scaffold(body: DateTimeWidget('HH:mm:ss')),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 1));
    clockService.refresh();
    await tester.pump();

    final afterRefresh = DateFormat('HH:mm:ss').format(clockService.now);
    expect(find.text(afterRefresh), findsOneWidget);
  });

  testWidgets("resuming the app refreshes the clock", (tester) async {
    final clockService = ClockService();
    addTearDown(clockService.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ClockService>.value(
        value: clockService,
        builder: (_, __) => MaterialApp(
          home: Scaffold(body: DateTimeWidget('HH:mm:ss')),
        ),
      ),
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    final afterResume = DateFormat('HH:mm:ss').format(clockService.now);
    expect(find.text(afterResume), findsOneWidget);
  });
}
