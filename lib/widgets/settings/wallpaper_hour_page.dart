import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum WallpaperDayNight { day, night }

class WallpaperHourPage extends StatelessWidget {
  static const String routeName = "wallpaper_hour_panel";

  final WallpaperDayNight section;

  const WallpaperHourPage({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Consumer<SettingsService>(
      builder: (context, service, _) {
        final isDay = section == WallpaperDayNight.day;
        final currentHour = isDay ? service.timeBasedDayStartHour : service.timeBasedNightStartHour;

        return Column(
          children: [
            SettingsPageHeader(title: isDay ? localizations.dayStartsAt : localizations.nightStartsAt),
            Expanded(
              child: ListView(
                children: [
                  for (var hour = 0; hour < 24; hour++)
                    _radioTile(
                      context,
                      service,
                      '${hour.toString().padLeft(2, '0')}:00',
                      hour,
                      isDay,
                      autofocus: currentHour == hour,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _radioTile(
    BuildContext context,
    SettingsService service,
    String label,
    int value,
    bool isDay, {
    bool autofocus = false,
  }) {
    final isSelected = isDay
        ? service.timeBasedDayStartHour == value
        : service.timeBasedNightStartHour == value;
    return FocusableSettingsTile(
      autofocus: autofocus,
      frameLeading: false,
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? Theme.of(context).colorScheme.secondary : Colors.grey,
      ),
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      onPressed: () =>
          isDay ? service.setTimeBasedDayStartHour(value) : service.setTimeBasedNightStartHour(value),
    );
  }
}
