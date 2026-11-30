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

import 'dart:io';

import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/providers/wallpaper_service.dart';
import 'package:arclauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:arclauncher/widgets/settings/gradient_panel_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_hour_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_sources_page.dart';
import 'package:arclauncher/widgets/tv_media_picker.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:arclauncher/l10n/app_localizations.dart';

import 'package:arclauncher/widgets/rounded_switch_list_tile.dart';

class WallpaperPanelPage extends StatelessWidget {
  static const String routeName = "wallpaper_panel";

  const WallpaperPanelPage({super.key});

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;

    return Column(
      children: [
        SettingsPageHeader(title: localizations.wallpaper),
        Expanded(
          child: ListView(
            children: [
              Consumer<SettingsService>(
                builder: (_, settings, __) {
                  return RoundedSwitchListTile(
                    title: Text(localizations.timeBasedWallpaper),
                    secondary: Icon(Icons.access_time),
                    value: settings.timeBasedWallpaperEnabled,
                    onChanged: (value) => settings.setTimeBasedWallpaperEnabled(value),
                  );
                },
              ),
              Consumer<SettingsService>(
                builder: (_, settings, __) {
                  if (settings.timeBasedWallpaperEnabled) {
                    return Column(
                      children: [
                        FocusableSettingsTile(
                          showChevron: true,
                          leading: Icon(Icons.wb_sunny),
                          title: Text(localizations.dayStartsAt),
                          onPressed: () => Navigator.of(context)
                              .pushNamed(WallpaperHourPage.routeName, arguments: WallpaperDayNight.day),
                        ),
                        FocusableSettingsTile(
                          showChevron: true,
                          leading: Icon(Icons.nights_stay),
                          title: Text(localizations.nightStartsAt),
                          onPressed: () => Navigator.of(context)
                              .pushNamed(WallpaperHourPage.routeName, arguments: WallpaperDayNight.night),
                        ),
                        FocusableSettingsTile(
                          leading: Icon(Icons.wb_sunny),
                          title: Text(localizations.pickDayWallpaper),
                          onPressed: () =>
                              _pickWallpaper(context, (s, media) => s.pickWallpaperDayFromUri(media.uri), false),
                        ),
                        FocusableSettingsTile(
                          leading: Icon(Icons.videocam_outlined),
                          title: Text(localizations.pickDayVideoWallpaper),
                          onPressed: () =>
                              _pickWallpaper(context, (s, media) => s.pickVideoWallpaperDay(File(media.path!)), true),
                        ),
                        FocusableSettingsTile(
                          leading: Icon(Icons.nights_stay),
                          title: Text(localizations.pickNightWallpaper),
                          onPressed: () =>
                              _pickWallpaper(context, (s, media) => s.pickWallpaperNightFromUri(media.uri), false),
                        ),
                        FocusableSettingsTile(
                          leading: Icon(Icons.videocam_outlined),
                          title: Text(localizations.pickNightVideoWallpaper),
                          onPressed: () =>
                              _pickWallpaper(context, (s, media) => s.pickVideoWallpaperNight(File(media.path!)), true),
                        ),
                      ],
                    );
                  } else {
                    return Column(
                      children: [
                        FocusableSettingsTile(
                          autofocus: true,
                          leading: Icon(Icons.gradient),
                          title: Text(localizations.gradient, style: Theme.of(context).textTheme.bodyMedium),
                          onPressed: () => Navigator.of(context).pushNamed(GradientPanelPage.routeName),
                        ),
                        FocusableSettingsTile(
                          leading: Icon(Icons.insert_drive_file_outlined),
                          title: Text(localizations.picture, style: Theme.of(context).textTheme.bodyMedium),
                          onPressed: () =>
                              _pickWallpaper(context, (s, media) => s.pickWallpaperFromUri(media.uri), false),
                        ),
                        FocusableSettingsTile(
                          leading: Icon(Icons.videocam_outlined),
                          title: Text(localizations.video, style: Theme.of(context).textTheme.bodyMedium),
                          onPressed: () =>
                              _pickWallpaper(context, (s, media) => s.pickVideoWallpaper(File(media.path!)), true),
                        ),
                      ],
                    );
                  }
                },
              ),
              FocusableSettingsTile(
                showChevron: true,
                leading: const Icon(Icons.burst_mode),
                title: Text(localizations.wallpaperDynamicSources, style: Theme.of(context).textTheme.bodyMedium),
                onPressed: () => Navigator.of(context).pushNamed(WallpaperSourcesPage.routeName),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickWallpaper(
    BuildContext context,
    Future<void> Function(WallpaperService, TvMediaSelection) action,
    bool isVideo,
  ) async {
    String? directory;
    if (!isVideo) {
      final settings = context.read<SettingsService>();
      final labels = AppLocalizations.of(context)!;
      final useFolder = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(labels.picture),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(labels.wallpaperBuiltInGallery),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(labels.wallpaperCustomFolder),
            ),
          ],
        ),
      );
      if (useFolder == null || !context.mounted) return;
      if (useFolder) {
        directory = await _choosePictureFolder(context, settings, labels);
        if (directory == null || !context.mounted) return;
      }
    }
    final media = await TvMediaPicker.show(
      context,
      mode: isVideo ? TvMediaPickerMode.video : TvMediaPickerMode.image,
      directory: directory,
    );
    if (media != null && context.mounted) {
      await action(context.read<WallpaperService>(), media);
    }
  }

  Future<String?> _choosePictureFolder(
    BuildContext context,
    SettingsService settings,
    AppLocalizations labels,
  ) async {
    var path = settings.pictureWallpaperDirectory;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(labels.wallpaperCustomFolder),
        content: TextFormField(
          autofocus: true,
          initialValue: path,
          decoration: InputDecoration(
            labelText: labels.wallpaperFolderPath,
            hintText: '/sdcard/Pictures/Wallpapers',
          ),
          onChanged: (value) => path = value,
          onFieldSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.pop(dialogContext, value.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(MaterialLocalizations.of(dialogContext).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () {
              if (path.trim().isNotEmpty) Navigator.pop(dialogContext, path.trim());
            },
            child: Text(labels.open),
          ),
        ],
      ),
    );
    if (result != null) await settings.setPictureWallpaperDirectory(result);
    return result;
  }

}
