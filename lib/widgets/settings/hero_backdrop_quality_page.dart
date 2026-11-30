import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:flutter/material.dart';

import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// Hero backdrop quality picker. Lower scales bake the backdrop at reduced
/// resolution: invisible behind the dark scrim, but the GPU textures (and
/// the re-upload burst when the surface is recreated on resume) shrink
/// quadratically. Changing the value re-bakes on the next frame.
class HeroBackdropQualityPage extends StatelessWidget {
  static const String routeName = "hero_backdrop_quality_panel";

  const HeroBackdropQualityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Consumer<SettingsService>(
      builder: (context, settings, _) {
        final current = settings.heroBackdropScale;
        return Column(
          children: [
            SettingsPageHeader(title: localizations.heroBackdropQuality),
            Expanded(
              child: ListView(
                children: [
                  _tile(
                    context: context,
                    autofocus: true,
                    selected: current >= 1.0,
                    title: localizations.heroBackdropQualityFull,
                    subtitle: localizations.heroBackdropQualityFullDescription,
                    onPressed: () => settings.setHeroBackdropScale(1.0),
                  ),
                  _tile(
                    context: context,
                    selected: current >= 0.5 && current < 1.0,
                    title: localizations.heroBackdropQualityBalanced,
                    subtitle: localizations.heroBackdropQualityBalancedDescription,
                    onPressed: () => settings.setHeroBackdropScale(0.5),
                  ),
                  _tile(
                    context: context,
                    selected: current < 0.5,
                    title: localizations.heroBackdropQualityPerformance,
                    subtitle: localizations.heroBackdropQualityPerformanceDescription,
                    onPressed: () => settings.setHeroBackdropScale(0.25),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _tile({
    required BuildContext context,
    required bool selected,
    required String title,
    required String subtitle,
    required VoidCallback onPressed,
    bool autofocus = false,
  }) {
    return FocusableSettingsTile(
      autofocus: autofocus,
      frameLeading: false,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? Theme.of(context).colorScheme.secondary : Colors.grey,
      ),
      title: Text(title),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      onPressed: onPressed,
    );
  }
}
