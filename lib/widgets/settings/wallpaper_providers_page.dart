import 'package:arclauncher/flauncher_channel.dart';
import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:arclauncher/widgets/settings/settings_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Lists installed Projectivy wallpaper provider plugins (e.g. Aerial Views)
/// and stores the selected one. Stage 1 of plugin wallpaper support: discovery
/// and selection; wallpaper playback from the selected provider lands with the
/// service binding stage.
class WallpaperProvidersPage extends StatefulWidget {
  static const String routeName = "wallpaper_providers_panel";

  const WallpaperProvidersPage({super.key});

  @override
  State<WallpaperProvidersPage> createState() => _WallpaperProvidersPageState();
}

class _WallpaperProvidersPageState extends State<WallpaperProvidersPage> {
  List<Map<String, dynamic>> _providers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProviders();
  }

  Future<void> _loadProviders() async {
    final providers = await FLauncherChannel().getWallpaperProviders();
    if (!mounted) return;
    setState(() {
      _providers = providers;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Consumer<SettingsService>(
      builder: (context, service, _) {
        final selectedUuid = service.wallpaperProviderUuid;
        return Column(
          children: [
            SettingsPageHeader(title: localizations.wallpaperPlugins),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      children: [
                        _radioTile(context, service, localizations.wallpaperPluginsNone, null),
                        for (final provider in _providers)
                          _radioTile(
                            context,
                            service,
                            provider['name'] as String? ?? provider['packageName'] as String,
                            provider['uuid'] as String,
                          ),
                        if (_providers.isEmpty && !_loading)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              localizations.noWallpaperPlugins,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white54),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        if (selectedUuid != null)
                          FocusableSettingsTile(
                            leading: const Icon(Icons.settings),
                            title: Text(
                              localizations.wallpaperProviderSettings,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            onPressed: () => FLauncherChannel().openWallpaperProviderSettings(selectedUuid),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _radioTile(BuildContext context, SettingsService service, String label, String? uuid) {
    final isSelected = service.wallpaperProviderUuid == uuid;
    return FocusableSettingsTile(
      autofocus: uuid == null && service.wallpaperProviderUuid == null,
      frameLeading: false,
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? Theme.of(context).colorScheme.secondary : Colors.grey,
      ),
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      onPressed: () => service.setWallpaperProviderUuid(uuid),
    );
  }
}
