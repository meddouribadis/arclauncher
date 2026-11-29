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

/// Groups the dynamic wallpaper sources (Unsplash, Openverse, Reddit, plugins)
/// behind one entry point, so the wallpaper panel stays a short list of
/// top-level choices. Pure navigation page: each tile opens the existing
/// source panel, nothing about the priority chain changes.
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
                    enabled: settings.unsplashSlideshowEnabled,
                    routeName: UnsplashSlideshowPanelPage.routeName,
                  ),
                  _sourceTile(
                    context: context,
                    icon: Icons.public,
                    title: localizations.openverseSlideshow,
                    enabled: settings.openverseSlideshowEnabled,
                    routeName: OpenverseSlideshowPanelPage.routeName,
                  ),
                  _sourceTile(
                    context: context,
                    icon: Icons.photo_library_outlined,
                    title: localizations.redditWallpaper,
                    enabled: settings.redditWallpaperEnabled,
                    routeName: RedditWallpaperPanelPage.routeName,
                  ),
                  _sourceTile(
                    context: context,
                    icon: Icons.extension,
                    title: localizations.wallpaperPlugins,
                    enabled: settings.wallpaperProviderUuid != null,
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
    required bool enabled,
    required String routeName,
    bool autofocus = false,
  }) {
    final localizations = AppLocalizations.of(context)!;
    return FocusableSettingsTile(
      autofocus: autofocus,
      showChevron: true,
      leading: Icon(icon),
      title: Text(title),
      subtitle: enabled ? Text(localizations.wallpaperSourceActive) : null,
      onPressed: () => Navigator.of(context).pushNamed(routeName),
    );
  }
}
