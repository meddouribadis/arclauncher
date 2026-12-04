import 'package:arclauncher/database.dart';
import 'package:arclauncher/providers/layout_backup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FLauncherDatabase source;
  late FLauncherDatabase target;

  setUp(() {
    source = FLauncherDatabase.inMemory();
    target = FLauncherDatabase.inMemory();
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  test('restores the layout and skips apps that are absent on the target', () async {
    final installed = AppsCompanion.insert(packageName: 'example.present', name: 'Present', version: '1');
    final absent = AppsCompanion.insert(packageName: 'example.absent', name: 'Absent', version: '1');
    await source.persistApps([installed, absent]);
    await target.persistApps([installed]);
    final category = await source.insertCategory(
      CategoriesCompanion.insert(name: 'Favorites', order: 1),
    );
    await source.insertSpacer(LauncherSpacersCompanion.insert(height: 24, order: 0));
    await source.insertAppsCategories([
      AppsCategoriesCompanion.insert(categoryId: category, appPackageName: 'example.present', order: 0),
      AppsCategoriesCompanion.insert(categoryId: category, appPackageName: 'example.absent', order: 1),
    ]);
    await target.insertCategory(CategoriesCompanion.insert(name: 'Old row', order: 0));

    final backup = await LayoutBackupService(source).exportLayout();
    expect(await LayoutBackupService(target).restoreLayout(backup), 1);
    expect((await target.getCategories()).single.name, 'Favorites');
    expect((await target.getLauncherSpacers()).single.height, 24);
    expect((await target.getAppsCategories()).single.appPackageName, 'example.present');
    expect((await target.getApplications()).single.packageName, 'example.present');
  });

  test('transfers portable switches and preserves device-local preferences', () async {
    SharedPreferences.setMockInitialValues({
      'show_watch_next_section': false,
      'local_slideshow_directory': '/source',
    });
    final sourcePrefs = await SharedPreferences.getInstance();
    final backup = await LayoutBackupService(source, preferences: sourcePrefs).exportLayout();

    SharedPreferences.setMockInitialValues({
      'show_watch_next_section': true,
      'show_category_titles': true,
      'local_slideshow_directory': '/target',
    });
    final targetPrefs = await SharedPreferences.getInstance();
    await LayoutBackupService(target, preferences: targetPrefs).restoreLayout(backup);

    expect(targetPrefs.getBool('show_watch_next_section'), false);
    expect(targetPrefs.containsKey('show_category_titles'), false);
    expect(targetPrefs.getString('local_slideshow_directory'), '/target');
  });

  test('rejects invalid portable settings before changing the layout', () async {
    SharedPreferences.setMockInitialValues({'show_watch_next_section': true});
    final prefs = await SharedPreferences.getInstance();
    await target.insertCategory(CategoriesCompanion.insert(name: 'Keep', order: 0));

    await expectLater(
      LayoutBackupService(target, preferences: prefs).restoreLayout(
        '{"version":1,"categories":[],"spacers":[],"settings":{"show_watch_next_section":1}}',
      ),
      throwsFormatException,
    );
    expect((await target.getCategories()).single.name, 'Keep');
    expect(prefs.getBool('show_watch_next_section'), true);
  });

  test('rejects an invalid layout before replacing existing rows', () async {
    await target.insertCategory(CategoriesCompanion.insert(name: 'Keep', order: 0));
    await expectLater(
      LayoutBackupService(target).restoreLayout(
        '{"version":1,"categories":[],"spacers":[{"height":0,"order":0}]}',
      ),
      throwsFormatException,
    );
    expect((await target.getCategories()).single.name, 'Keep');
  });
}
