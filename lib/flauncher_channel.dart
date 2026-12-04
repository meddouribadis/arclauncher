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

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class FLauncherChannel {
  static const _methodChannel = MethodChannel('me.efesser.flauncher/method');
  static const _appsEventChannel = EventChannel('me.efesser.flauncher/event_apps');
  static const _networkEventChannel = EventChannel('me.efesser.flauncher/event_network');

  static const _watchNextMaxItems = 50;

  static VoidCallback? _homePressedHandler;
  static VoidCallback? _clockChangedHandler;

  /// Called when HOME is pressed while the launcher is already on screen.
  static void setHomePressedHandler(VoidCallback? onHomePressed) {
    _homePressedHandler = onHomePressed;
    _syncMethodCallHandler();
  }

  /// Called when the system clock changes (NTP sync, manual set, timezone).
  static void setClockChangedHandler(VoidCallback? onClockChanged) {
    _clockChangedHandler = onClockChanged;
    _syncMethodCallHandler();
  }

  /// Both events share the method channel, whose call handler is a single
  /// slot; dispatch every known method from one installed handler.
  static void _syncMethodCallHandler() {
    if (_homePressedHandler == null && _clockChangedHandler == null) {
      _methodChannel.setMethodCallHandler(null);
      return;
    }
    _methodChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'homePressed':
          _homePressedHandler?.call();
        case 'clockChanged':
          _clockChangedHandler?.call();
      }
    });
  }

  static Stream<void> watchNextChanges() =>
      const EventChannel('me.efesser.flauncher/event_watch_next')
          .receiveBroadcastStream().map<void>((_) {});

  static Future<void> openNotificationOverlaySettings({required bool russian}) =>
      _methodChannel.invokeMethod<void>('openNotificationOverlaySettings', russian);

  Future<List<Map<dynamic, dynamic>>> getApplications() async {
    List<Map<dynamic, dynamic>>? applications = await _methodChannel.invokeListMethod("getApplications");
    return applications!;
  }

  Future<Uint8List> getApplicationBanner(String packageName) async {
    Uint8List bytes = await _methodChannel.invokeMethod("getApplicationBanner", packageName);
    return bytes;
  }

  Future<Uint8List> getApplicationIcon(String packageName) async {
    Uint8List bytes = await _methodChannel.invokeMethod("getApplicationIcon", packageName);
    return bytes;
  }

  Future<bool> applicationExists(String packageName) async =>
      await _methodChannel.invokeMethod('applicationExists', packageName);

  Future<void> launchActivityFromAction(String action) async => await _methodChannel.invokeMethod('launchActivityFromAction', action);

  Future<void> launchApp(String packageName) async => await _methodChannel.invokeMethod('launchApp', packageName);

  Future<void> openSettings() async => await _methodChannel.invokeMethod('openSettings');

  Future<void> openAppInfo(String packageName) async => await _methodChannel.invokeMethod('openAppInfo', packageName);

  Future<void> uninstallApp(String packageName) async => await _methodChannel.invokeMethod('uninstallApp', packageName);

  Future<bool> isDefaultLauncher() async => await _methodChannel.invokeMethod('isDefaultLauncher');

  Future<bool> checkForGetContentAvailability() async =>
      await _methodChannel.invokeMethod("checkForGetContentAvailability");

  /// Picks a single file through the system file explorer (ACTION_GET_CONTENT)
  /// and returns its content URI, or null when the user cancels or no explorer
  /// can handle the request.
  Future<String?> pickFileViaFileExplorer(String mimeType) async =>
      await _methodChannel.invokeMethod<String>("pickFileViaFileExplorer", mimeType);

  Future<Map<String, dynamic>> getActiveNetworkInformation() async {
    Map<dynamic, dynamic> map = await _methodChannel.invokeMethod("getActiveNetworkInformation");
    return map.cast<String, dynamic>();
  }

  Future<int> getDailyWifiUsage() async {
    try {
      final int usage = await _methodChannel.invokeMethod("getDailyWifiUsage");
      return usage;
    } on PlatformException catch (_) {
      return -1;
    }
  }

  Future<int> getWeeklyWifiUsage() async {
    try {
      final int usage = await _methodChannel.invokeMethod("getWeeklyWifiUsage");
      return usage;
    } on PlatformException catch (_) {
      return -1;
    }
  }

  Future<int> getMonthlyWifiUsage() async {
    try {
      final int usage = await _methodChannel.invokeMethod("getMonthlyWifiUsage");
      return usage;
    } on PlatformException catch (_) {
      return -1;
    }
  }

  Future<bool> checkUsageStatsPermission() async =>
      await _methodChannel.invokeMethod("checkUsageStatsPermission");

  Future<void> requestUsageStatsPermission() async =>
      await _methodChannel.invokeMethod("requestUsageStatsPermission");

  Future<void> openWifiSettings() async =>
      await _methodChannel.invokeMethod("openWifiSettings");

  Future<void> startAmbientMode() async =>
      await _methodChannel.invokeMethod("startAmbientMode");

  Future<bool> checkMediaPermissions() async =>
      await _methodChannel.invokeMethod("checkMediaPermissions");

  Future<bool> areMediaPermissionsAvailable() async {
    try {
      final bool? result =
          await _methodChannel.invokeMethod<bool>("areMediaPermissionsAvailable");
      return result ?? false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestMediaPermissions() async =>
      await _methodChannel.invokeMethod("requestMediaPermissions");

  Future<List<Map<String, dynamic>>> getMediaStoreImages() async {
    List<Map<dynamic, dynamic>>? images = await _methodChannel.invokeListMethod("getMediaStoreImages");
    return images?.map((e) => e.cast<String, dynamic>()).toList() ?? [];
  }

  Future<List<Map<String, dynamic>>> getMediaStoreVideos() async {
    List<Map<dynamic, dynamic>>? videos = await _methodChannel.invokeListMethod("getMediaStoreVideos");
    return videos?.map((e) => e.cast<String, dynamic>()).toList() ?? [];
  }

  /// Installed Projectivy wallpaper provider plugins (e.g. Aerial Views).
  Future<List<Map<String, dynamic>>> getWallpaperProviders() async {
    List<Map<dynamic, dynamic>>? providers =
        await _methodChannel.invokeListMethod("getWallpaperProviders");
    return providers?.map((e) => e.cast<String, dynamic>()).toList() ?? [];
  }

  /// Opens the settings screen of the provider plugin with this uuid, when it
  /// declares a settingsActivity.
  Future<bool> openWallpaperProviderSettings(String uuid) async =>
      await _methodChannel.invokeMethod<bool>("openWallpaperProviderSettings", uuid) ?? false;

  /// Fetches one random usable wallpaper from the selected provider plugin.
  /// Video wallpapers stream by [PluginWallpaper.uri] (never copied into
  /// memory); image wallpapers come back as [PluginWallpaper.bytes]. An empty
  /// [PluginWallpaper.type] means the provider had nothing to offer.
  Future<PluginWallpaper> getPluginWallpaper(String uuid) async {
    try {
      final result = await _methodChannel.invokeMethod('getPluginWallpaper', uuid);
      if (result is Map) {
        final type = result['type'] as String? ?? '';
        if (type == 'video') {
          return PluginWallpaper(type: type, uri: result['uri'] as String?);
        }
        return PluginWallpaper(type: type, bytes: result['bytes'] as Uint8List? ?? Uint8List(0));
      }
      return PluginWallpaper();
    } on PlatformException {
      return PluginWallpaper();
    }
  }

  Future<Uint8List?> getMediaStoreVideoThumbnail(int id, {String? path}) async {
    try {
      return await _methodChannel.invokeMethod<Uint8List>(
        "getMediaStoreVideoThumbnail",
        {"id": id, "path": path},
      );
    } on PlatformException {
      return null;
    }
  }

  Future<bool> installApk(String apkPath) async =>
      await _methodChannel.invokeMethod("installApk", apkPath);

  Future<String?> getPrimaryAbi() async =>
      await _methodChannel.invokeMethod<String>("getPrimaryAbi");

  Future<void> requestInstallUnknownAppsPermission() async =>
      await _methodChannel.invokeMethod("requestInstallUnknownAppsPermission");

  void addAppsChangedListener(void Function(Map<String, dynamic>) listener) =>
      _appsEventChannel.receiveBroadcastStream().listen((event) {
        Map<dynamic, dynamic> eventMap = event;
        listener(eventMap.cast<String, dynamic>());
      });

  void addNetworkChangedListener(void Function(Map<String, dynamic>) listener) =>
      _networkEventChannel.receiveBroadcastStream().listen((event) {
        Map<dynamic, dynamic> eventMap = event;
        listener(eventMap.cast<String, dynamic>());
      });

  // Watch Next / TV Channels API
  Future<bool> checkWatchNextPermission() async =>
      await _methodChannel.invokeMethod('checkWatchNextPermission') ?? false;

  Future<void> requestWatchNextPermission() async =>
      await _methodChannel.invokeMethod('requestWatchNextPermission');

  Future<List<Map<dynamic, dynamic>>> getWatchNextItems() async {
    try {
      var result = await _methodChannel.invokeMethod('getWatchNextItems', _watchNextMaxItems);
      if (result == null) return [];
      return (result as List).cast<Map<dynamic, dynamic>>();
    } on PlatformException {
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<bool> launchWatchNextItem(String? packageName, String? contentId, String? action) async {
    try {
      var result = await _methodChannel.invokeMethod('launchWatchNextItem', {
        'packageName': packageName,
        'contentId': contentId,
        'action': action,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Load image bytes from a content:// URI (for Watch Next posters)
  Future<Uint8List> loadContentUriImage(String contentUri) async {
    try {
      var result = await _methodChannel.invokeMethod('loadContentUriImage', contentUri);
      return result ?? Uint8List(0);
    } on PlatformException {
      return Uint8List(0);
    } catch (e) {
      return Uint8List(0);
    }
  }

  /// Load a Watch Next image from a content:// or http(s) URI, scaled to the screen and cached on disk
  Future<Uint8List> loadWatchNextImage(String uri) async {
    try {
      var result = await _methodChannel.invokeMethod('loadWatchNextImage', uri);
      return result ?? Uint8List(0);
    } on PlatformException {
      return Uint8List(0);
    } catch (e) {
      return Uint8List(0);
    }
  }

  /// Delete the cached Watch Next images so they are loaded from their providers again
  Future<void> clearWatchNextImageCache() async =>
      await _methodChannel.invokeMethod('clearWatchNextImageCache');
}

/// One wallpaper handed over by a Projectivy provider plugin.
class PluginWallpaper {
  /// "image", "video" or empty when the provider had nothing to offer.
  final String type;
  final String? uri;
  final Uint8List? bytes;

  const PluginWallpaper({this.type = "", this.uri, this.bytes});
}
