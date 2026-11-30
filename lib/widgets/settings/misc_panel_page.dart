import 'dart:io';

import 'package:arclauncher/flauncher_channel.dart';

import 'package:arclauncher/providers/apps_service.dart';
import 'package:arclauncher/providers/layout_backup_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/rounded_switch_list_tile.dart';
import 'package:arclauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:arclauncher/widgets/settings/watch_next_panel_page.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:arclauncher/l10n/app_localizations.dart';

class MiscPanelPage extends StatefulWidget {
  static const String routeName = "misc_panel";

  const MiscPanelPage({Key? key}) : super(key: key);

  @override
  State<MiscPanelPage> createState() => _MiscPanelPageState();
}

class _MiscPanelPageState extends State<MiscPanelPage> {
  bool _busy = false;

  Future<void> _backup({required bool restore}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ru = Localizations.localeOf(context).languageCode == 'ru';
    final service = context.read<LayoutBackupService>();
    final apps = context.read<AppsService>();
    final settings = context.read<SettingsService>();
    String message;
    try {
      final directory = await getApplicationSupportDirectory();
      final file = File('${directory.path}/arc-layout-backup.json');
      if (restore) {
        if (!await file.exists()) {
          message = ru ? 'Копия не найдена' : 'No backup found';
        } else {
          if (!mounted) return;
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(ru ? 'Восстановить копию?' : 'Restore backup?'),
              content: Text(ru
                  ? 'Текущая раскладка и сохранённые в копии настройки будут заменены.'
                  : 'This replaces the current layout and the settings in the backup.'),
              actions: [
                TextButton(
                  autofocus: true,
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(ru ? 'Отмена' : 'Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(ru ? 'Восстановить' : 'Restore'),
                ),
              ],
            ),
          );
          if (!mounted || confirmed != true) return;
          final skipped = await service.restoreLayout(await file.readAsString());
          settings.applyRestoredPreferences();
          await apps.reloadAfterLayoutRestore();
          message = ru ? 'Копия восстановлена. Пропущено плиток: $skipped'
              : 'Backup restored. Skipped tiles: $skipped';
        }
      } else {
        final temporary = File('${file.path}.tmp');
        await temporary.writeAsString(await service.exportLayout(), flush: true);
        await temporary.rename(file.path);
        message = ru ? 'Копия сохранена' : 'Backup saved';
      }
    } catch (error) {
      debugPrint("Layout backup failed: $error");
      message = ru ? 'Не удалось выполнить операцию с копией' : 'Backup operation failed';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    SettingsService settingsService = Provider.of(context);
    final ru = Localizations.localeOf(context).languageCode == 'ru';

    return Column(
      children: [
        SettingsPageHeader(title: localizations.miscellaneous),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              RoundedSwitchListTile(
                autofocus: true,
                value: settingsService.appHighlightAnimationEnabled,
                onChanged: (value) => settingsService.setAppHighlightAnimationEnabled(value),
                title: Text(localizations.appCardHighlightAnimation, style: Theme.of(context).textTheme.bodyMedium),
                secondary: Icon(Icons.filter_center_focus),
              ),
              FocusableSettingsTile(
                leading: const Icon(Icons.notifications_outlined),
                title: Text(ru ? 'Уведомления поверх приложений' : 'Notification banners'),
                onPressed: () => FLauncherChannel.openNotificationOverlaySettings(russian: ru),
              ),
              FocusableSettingsTile(
                leading: const Icon(Icons.save_outlined),
                title: Text(ru ? 'Сохранить резервную копию' : 'Save backup'),
                onPressed: () => _backup(restore: false),
              ),
              FocusableSettingsTile(
                leading: const Icon(Icons.restore),
                title: Text(ru ? 'Восстановить резервную копию' : 'Restore backup'),
                onPressed: () => _backup(restore: true),
              ),
              RoundedSwitchListTile(
                value: settingsService.appKeyClickEnabled,
                onChanged: (value) => settingsService.setAppKeyClickEnabled(value),
                title: Text(localizations.appKeyClick, style: Theme.of(context).textTheme.bodyMedium),
                secondary: Icon(Icons.notifications_active),
              ),
              RoundedSwitchListTile(
                value: settingsService.showCategoryTitles,
                onChanged: (value) => settingsService.setShowCategoryTitles(value),
                title: Text(localizations.showCategoryTitles, style: Theme.of(context).textTheme.bodyMedium),
                secondary: Icon(Icons.abc),
              ),
              RoundedSwitchListTile(
                value: settingsService.showAppNamesBelowIcons,
                onChanged: (value) => settingsService.setShowAppNamesBelowIcons(value),
                title: Text(localizations.showAppNamesBelowIcons, style: Theme.of(context).textTheme.bodyMedium),
                secondary: Icon(Icons.subtitles),
              ),
              RoundedSwitchListTile(
                value: settingsService.showFocusBorders,
                onChanged: (value) => settingsService.setShowFocusBorders(value),
                title: Text(localizations.showFocusBorders, style: Theme.of(context).textTheme.bodyMedium),
                secondary: Icon(Icons.border_outer),
              ),
              FocusableSettingsTile(
                showChevron: true,
                leading: const Icon(Icons.play_circle_outline),
                title: Text(localizations.watchNextSectionTitle, style: Theme.of(context).textTheme.bodyMedium),
                onPressed: () => Navigator.of(context).pushNamed(WatchNextPanelPage.routeName),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
