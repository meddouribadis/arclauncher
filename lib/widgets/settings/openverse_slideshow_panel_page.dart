import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/rounded_switch_list_tile.dart';
import 'package:arclauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Openverse slideshow source: keyless and CC-licensed (api.openverse.org),
/// unlike the Unsplash source.
class OpenverseSlideshowPanelPage extends StatelessWidget {
  static const String routeName = "openverse_slideshow_panel";

  const OpenverseSlideshowPanelPage({super.key});

  int _nextInterval(int current) {
    final choices = SettingsService.openverseIntervalChoices;
    final index = choices.indexOf(current);
    return choices[(index + 1) % choices.length];
  }

  Future<void> _editQuery(BuildContext context, SettingsService settings) async {
    final localizations = AppLocalizations.of(context)!;
    final query = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        insetPadding: const EdgeInsets.only(bottom: 120),
        contentPadding: const EdgeInsets.all(24),
        title: Text(localizations.openverseQuery),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(localizations.openverseQueryHelp),
          ),
          TextFormField(
            autofocus: true,
            initialValue: settings.openverseQuery,
            keyboardType: TextInputType.text,
            onFieldSubmitted: (value) => Navigator.of(context).pop(value),
          ),
        ],
      ),
    );
    if (query != null && query.trim().isNotEmpty) {
      await settings.setOpenverseQuery(query.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Consumer<SettingsService>(
      builder: (context, settings, _) {
        return Column(
          children: [
            SettingsPageHeader(title: localizations.openverseSlideshow),
            Expanded(
              child: ListView(
                children: [
                  RoundedSwitchListTile(
                    autofocus: true,
                    title: Text(localizations.openverseEnable),
                    secondary: const Icon(Icons.slideshow),
                    value: settings.openverseSlideshowEnabled,
                    onChanged: (value) => settings.setOpenverseSlideshowEnabled(value),
                  ),
                  FocusableSettingsTile(
                    leading: const Icon(Icons.search),
                    title: Text(localizations.openverseQuery),
                    trailing: Text(settings.openverseQuery),
                    onPressed: () => _editQuery(context, settings),
                  ),
                  FocusableSettingsTile(
                    leading: const Icon(Icons.timer_outlined),
                    title: Text(localizations.openverseInterval),
                    trailing: Text(localizations.unsplashIntervalMinutes(settings.openverseIntervalMinutes)),
                    onPressed: () =>
                        settings.setOpenverseIntervalMinutes(_nextInterval(settings.openverseIntervalMinutes)),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
