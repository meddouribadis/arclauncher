import 'package:arclauncher/models/app.dart';
import 'package:arclauncher/models/category.dart';
import 'package:arclauncher/providers/apps_service.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/app_card.dart';
import 'package:arclauncher/widgets/category_clean_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Minimal stand-in for [SettingsService]: only the getters read by
/// [CategoryCleanRow] and [AppCard] are real; everything else answers null
/// through noSuchMethod (same manual-fake approach as dock_blur_stale_test).
class _FakeSettingsService implements SettingsService {
  @override
  bool get showAppNamesBelowIcons => false;

  @override
  bool get appHighlightAnimationEnabled => false;

  @override
  String get accentColorHex => "ffffff";

  @override
  bool get showFocusBorders => false;

  @override
  double get focusBorderThickness => 1.0;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Minimal stand-in for [AppsService]: app images stay deliberately
/// unresolved (noSuchMethod answers null, which throws inside AppCard's
/// try/catch and renders the app name), so no image decoding runs here.
class _FakeAppsService implements AppsService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

List<App> _apps(int count) => List.generate(
    count,
    (i) => App(
        packageName: "pkg$i", name: "App $i", version: "1.0", hidden: false));

Widget _pumpHarness(Category category, List<App> applications) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsService>.value(value: _FakeSettingsService()),
      ChangeNotifierProvider<AppsService>.value(value: _FakeAppsService()),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 1200,
            height: 300,
            child: CategoryCleanRow(
              category: category,
              applications: applications,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final columns in [6, 7]) {
    testWidgets("dock row renders $columns slots for columnsCount=$columns",
        (tester) async {
      // One more app than slots: the extra app must not get a card, it used
      // to be invisible because the row was hardcoded to a static 6.
      final applications = _apps(columns + 1);
      final category = Category.withApplications(
        name: "Favorites",
        applications: applications,
        columnsCount: columns,
      );

      await tester.pumpWidget(_pumpHarness(category, applications));
      await tester.pumpAndSettle();

      // The slot row of CategoryCleanRow: every direct child is an Expanded.
      final slotRows = tester.widgetList<Row>(
        find.byWidgetPredicate((w) =>
            w is Row &&
            w.children.isNotEmpty &&
            w.children.every((c) => c is Expanded)),
      );
      expect(slotRows, isNotEmpty);
      expect(
        slotRows.first.children.length,
        columns,
        reason: "the row must expose exactly as many slots as the category "
            "column count setting",
      );

      expect(
        find.byType(AppCard),
        findsNWidgets(columns),
        reason: "apps beyond the configured slot count must not be built",
      );
    });
  }
}
