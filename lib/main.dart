/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async';

import 'package:arclauncher/database.dart';
import 'package:arclauncher/flauncher_channel.dart';
import 'package:arclauncher/providers/apps_service.dart';
import 'package:arclauncher/providers/layout_backup_service.dart';
import 'package:arclauncher/providers/clock_service.dart';
import 'package:arclauncher/providers/launcher_state.dart';
import 'package:arclauncher/providers/network_service.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/providers/brightness_service.dart';
import 'package:arclauncher/providers/wallpaper_service.dart';
import 'package:arclauncher/providers/watch_next_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'flauncher_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initializeDateFormatting();

  final sharedPreferences = await SharedPreferences.getInstance();
  final fLauncherChannel = FLauncherChannel();
  final fLauncherDatabase = FLauncherDatabase(connect());

  final clockService = ClockService();
  FLauncherChannel.setClockChangedHandler(clockService.refresh);

  runApp(MultiProvider(
      providers: [
        Provider(create: (_) => LayoutBackupService(fLauncherDatabase, preferences: sharedPreferences)),
        ChangeNotifierProvider.value(value: clockService),
        ChangeNotifierProvider(
            create: (_) => SettingsService(sharedPreferences),
            lazy: false),
        ChangeNotifierProvider(create: (_) => AppsService(fLauncherChannel, fLauncherDatabase)),
        ChangeNotifierProvider(create: (_) => LauncherState()),
        ChangeNotifierProvider(create: (_) => NetworkService(fLauncherChannel)),
        ChangeNotifierProvider(
            create: (context) {
              SettingsService settingsService = Provider.of(context, listen: false);
              return WallpaperService(settingsService);
            }
        ),
        ChangeNotifierProvider(
            create: (_) => BrightnessService(sharedPreferences),
            lazy: false
        ),
        ChangeNotifierProvider(
            create: (context) {
              final settingsService = Provider.of<SettingsService>(context, listen: false);
              return WatchNextService(fLauncherChannel, settingsService: settingsService, changes: FLauncherChannel.watchNextChanges());
            },
            lazy: false
        ),
      ],
      child: FLauncherApp()
    )
  );
}
