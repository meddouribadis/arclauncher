import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:drift/drift.dart';
import 'package:arclauncher/database.dart';
import 'package:arclauncher/models/category.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Portable layout snapshot. The installed-app catalog belongs to each device.
class LayoutBackupService {
  LayoutBackupService(this._database, {SharedPreferences? preferences})
      : _preferences = preferences;

  final FLauncherDatabase _database;
  final SharedPreferences? _preferences;

  // Keep paths, credentials, hardware flags and device-local state out of backups.
  static const _portableSwitches = {
    'auto_hide_app_bar',
    'hide_status_bar_in_grid',
    'show_category_titles',
    'show_app_names_below_icons',
    'show_date_in_status_bar',
    'show_time_in_status_bar',
    'show_wifi_widget_in_status_bar',
    'show_network_indicator_in_status_bar',
    'show_watch_next_section',
    'watch_next_big_picture_mode',
    'watch_next_hide_programs_without_images',
    'dock_backdrop_filter_disabled',
    'background_blur_disabled',
    'dock_dark_background',
    'dock_shadow_enabled',
    'show_focus_borders',
    'show_weather_in_status_bar',
    'show_cpu_in_status_bar',
  };

  Future<String> exportLayout() => _database.transaction(() async {
    final categories = await _database.getCategories();
    final spacers = await _database.getLauncherSpacers();
    final memberships = await _database.getAppsCategories();

    return jsonEncode({
      'version': 1,
      if (_preferences case final preferences?)
        'settings': {
          for (final key in _portableSwitches) key: preferences.getBool(key),
        },
      'categories': [
        for (final category in categories)
          {
            'name': category.name,
            'order': category.order,
            'sort': category.sort.name,
            'type': category.type.name,
            'rowHeight': category.rowHeight,
            'columnsCount': category.columnsCount,
            'apps': {
              for (final membership in memberships)
                if (membership.categoryId == category.id)
                  membership.appPackageName: membership.order,
            },
          },
      ],
      'spacers': [
        for (final spacer in spacers)
          {'height': spacer.height, 'order': spacer.order},
      ],
    });
  });

  Future<int> restoreLayout(String json) async {
    final root = jsonDecode(json);
    if (root is! Map<String, dynamic> || root['version'] != 1 ||
        root['categories'] is! List || root['spacers'] is! List) {
      throw const FormatException('Unsupported layout backup');
    }

    final settings = _readSettings(root);
    final preferences = _preferences;
    if (settings.isNotEmpty && preferences == null) {
      throw StateError('Settings storage is required to restore this backup');
    }

    final categories = <(CategoriesCompanion, Map<String, int>)>[];
    final spacers = <LauncherSpacersCompanion>[];
    final orders = <int>{};
    for (final value in root['categories'] as List) {
      if (value is! Map<String, dynamic> ||
          value['name'] is! String || (value['name'] as String).trim().isEmpty ||
          value['sort'] is! String || value['type'] is! String ||
          value['apps'] is! Map<String, dynamic>) {
        throw const FormatException('Invalid category');
      }
      final order = _sectionOrder(value, orders);
      final sort = CategorySort.values.where((sort) => sort.name == value['sort']).firstOrNull;
      final type = CategoryType.values.where((type) => type.name == value['type']).firstOrNull;
      if (sort == null || type == null) throw const FormatException('Invalid category style');
      final apps = <String, int>{};
      for (final entry in (value['apps'] as Map<String, dynamic>).entries) {
        if (entry.key.trim().isEmpty || entry.value is! int || (entry.value as int) < 0) {
          throw const FormatException('Invalid app membership');
        }
        apps[entry.key] = entry.value as int;
      }
      categories.add((
        CategoriesCompanion.insert(
          name: value['name'] as String,
          order: order,
          sort: Value(sort),
          type: Value(type),
          rowHeight: Value(_dimension(value['rowHeight'], min: 80, max: 150, step: 10)),
          columnsCount: Value(_dimension(value['columnsCount'], min: 5, max: 10)),
        ),
        apps,
      ));
    }
    for (final value in root['spacers'] as List) {
      if (value is! Map<String, dynamic>) throw const FormatException('Invalid spacer');
      spacers.add(LauncherSpacersCompanion.insert(
        height: _dimension(value['height'], min: 1, max: 500),
        order: _sectionOrder(value, orders),
      ));
    }

    final previousSettings = <String, bool?>{};
    try {
      return await _database.transaction(() async {
        final installed = (await _database.getApplications()).map((app) => app.packageName).toSet();
        await _database.delete(_database.appsCategories).go();
        await _database.delete(_database.categories).go();
        await _database.delete(_database.launcherSpacers).go();

        var skipped = 0;
        for (final (category, apps) in categories) {
          final id = await _database.insertCategory(category);
          final memberships = <AppsCategoriesCompanion>[];
          for (final entry in apps.entries) {
            if (!installed.contains(entry.key)) {
              skipped++;
              continue;
            }
            memberships.add(AppsCategoriesCompanion.insert(
              categoryId: id,
              appPackageName: entry.key,
              order: entry.value,
            ));
          }
          await _database.insertAppsCategories(memberships);
        }
        for (final spacer in spacers) {
          await _database.insertSpacer(spacer);
        }
        if (preferences != null) {
          for (final entry in settings.entries) {
            previousSettings[entry.key] = preferences.getBool(entry.key);
            await _writeSwitch(preferences, entry.key, entry.value);
          }
        }
        return skipped;
      });
    } catch (_) {
      if (preferences != null) {
        for (final entry in previousSettings.entries) {
          await _writeSwitch(preferences, entry.key, entry.value);
        }
      }
      rethrow;
    }
  }

  static Map<String, bool?> _readSettings(Map<String, dynamic> root) {
    if (!root.containsKey('settings')) return {};
    final values = root['settings'];
    if (values is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup settings');
    }
    final settings = <String, bool?>{};
    for (final entry in values.entries) {
      if (!_portableSwitches.contains(entry.key)) continue;
      final value = entry.value;
      if (value != null && value is! bool) {
        throw const FormatException('Invalid backup setting');
      }
      settings[entry.key] = value as bool?;
    }
    return settings;
  }

  static Future<void> _writeSwitch(
    SharedPreferences preferences,
    String key,
    bool? value,
  ) async {
    final saved = await (value == null
        ? preferences.remove(key)
        : preferences.setBool(key, value));
    if (!saved) throw StateError('Could not save backup setting: $key');
  }

  static int _sectionOrder(Map<String, dynamic> section, Set<int> orders) {
    final order = section['order'];
    if (order is! int || order < 0 || !orders.add(order)) {
      throw const FormatException('Invalid section order');
    }
    return order;
  }

  static int _dimension(Object? value, {
    required int min,
    required int max,
    int step = 1,
  }) {
    if (value is! int || value < min || value > max || (value - min) % step != 0) {
      throw const FormatException('Invalid layout dimension');
    }
    return value;
  }
}
