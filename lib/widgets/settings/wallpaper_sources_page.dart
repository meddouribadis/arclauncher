import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:arclauncher/widgets/settings/reddit_wallpaper_panel_page.dart';
import 'package:arclauncher/widgets/settings/openverse_slideshow_panel_page.dart';
import 'package:arclauncher/widgets/settings/unsplash_slideshow_panel_page.dart';
import 'package:arclauncher/widgets/settings/wallpaper_providers_page.dart';
import 'package:flutter/material.dart';

import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// The dynamic wallpaper source selector: enabling a source disables the
/// others (see [SettingsService]), so exactly one dynamic source can be
/// active at a time. Tapping a tile activates it and opens its settings
/// panel; the plugin source can only be activated by picking a provider in
/// its panel, so its tile just navigates.
class WallpaperSourcesPage extends StatelessWidget {
  static const String routeName = "wallpaper_sources_panel";

  const WallpaperSourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Consumer<SettingsService>(
      builder: (context, settings, _) {
        return Column(
          children: [
            SettingsPageHeader(title: localizations.wallpaperDynamicSources),
            Expanded(
              child: ListView(
                children: [
                  _sourceTile(
                    context: context,
                    autofocus: true,
                    icon: Icons.slideshow,
                    title: localizations.unsplashSlideshow,
                    selected: settings.unsplashSlideshowEnabled,
                    routeName: UnsplashSlideshowPanelPage.routeName,
                    onActivate: () => settings.setUnsplashSlideshowEnabled(true),
                  ),
                  _sourceTile(
                    context: context,
                    icon: Icons.public,
                    title: localizations.openverseSlideshow,
                    selected: settings.openverseSlideshowEnabled,
                    routeName: OpenverseSlideshowPanelPage.routeName,
                    onActivate: () => settings.setOpenverseSlideshowEnabled(true),
                  ),
                  _sourceTile(
                    context: context,
                    icon: Icons.photo_library_outlined,
                    title: localizations.redditWallpaper,
                    selected: settings.redditWallpaperEnabled,
                    routeName: RedditWallpaperPanelPage.routeName,
                    onActivate: () => settings.setRedditWallpaperEnabled(true),
                  ),
                  _sourceTile(
                    context: context,
                    icon: Icons.extension,
                    title: localizations.wallpaperPlugins,
                    selected: settings.wallpaperProviderUuid != null,
                    routeName: WallpaperProvidersPage.routeName,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _sourceTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required bool selected,
    required String routeName,
    VoidCallback? onActivate,
    bool autofocus = false,
  }) {
    final accentColor = Theme.of(context).colorScheme.secondary;
    return FocusableSettingsTile(
      autofocus: autofocus,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: selected ? accentColor : Colors.grey,
          ),
          const SizedBox(width: 12),
          Icon(icon),
        ],
      ),
      title: Text(title),
      onPressed: () {
        onActivate?.call();
        Navigator.of(context).pushNamed(routeName);
      },
    );
  }
}
