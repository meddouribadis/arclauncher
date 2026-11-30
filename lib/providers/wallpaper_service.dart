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
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:arclauncher/flauncher_channel.dart';
import 'package:arclauncher/gradients.dart';
import 'package:arclauncher/providers/reddit_slideshow.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/providers/unsplash_slideshow.dart';
import 'package:arclauncher/providers/openverse_slideshow.dart';
import 'package:flutter/cupertino.dart';
import 'package:path_provider/path_provider.dart';

class WallpaperService extends ChangeNotifier {
  final SettingsService _settingsService;
  final FLauncherChannel _channel = FLauncherChannel();

  late File _wallpaperFile;
  late File _wallpaperDayFile;
  late File _wallpaperNightFile;
  late File _wallpaperVideoFile;
  late File _wallpaperDayVideoFile;
  late File _wallpaperNightVideoFile;
  bool _initialized = false;
  Timer? _timer;
  int _wallpaperRevision = 0;

  late UnsplashSlideshow _slideshow;
  Timer? _slideshowTimer;
  final Random _random = Random();
  File? _slideshowFile;

  late OpenverseSlideshow _openverseSlideshow;
  Timer? _openverseTimer;
  File? _openverseFile;
  (bool, int, String) _lastOpenverseConfig = (false, 0, '');
  (bool, int, String) get _openverseConfig =>
      (_settingsService.openverseSlideshowEnabled, _settingsService.openverseIntervalMinutes,
          _settingsService.openverseQuery);

  late RedditSlideshow _redditSlideshow;
  Timer? _redditTimer;
  Timer? _redditDebounce;
  File? _redditFile;

  // Projectivy wallpaper provider plugin (see #67): one fetch every 30
  // minutes, zero work while no provider is selected.
  static const Duration pluginWallpaperRefresh = Duration(minutes: 30);
  File? _pluginWallpaperFile;
  Timer? _pluginTimer;
  String? _lastPluginUuid;
  String? _pluginWallpaperVideoUri;

  /// Current plugin video wallpaper, streamed from the provider; only exposed
  /// while a provider is selected.
  String? get pluginWallpaperVideoUri =>
      _settingsService.wallpaperProviderUuid != null ? _pluginWallpaperVideoUri : null;

  /// Whether any video wallpaper (local or plugin) covers the screen.
  bool get hasVideoBackground => wallpaperVideoFile != null || pluginWallpaperVideoUri != null;

  static const Duration redditConfigDebounce = Duration(seconds: 3);

  /// Credit to display while the Reddit wallpaper is on screen.
  String? get redditWallpaperCredit {
    if (!_settingsService.redditWallpaperEnabled || _redditFile == null) return null;
    final sub = _settingsService.redditCurrentSubreddit;
    final author = _settingsService.redditCurrentAuthor;
    if (sub != null && sub.isNotEmpty) {
      if (author != null && author.isNotEmpty) {
        return "r/$sub • u/$author";
      }
      return "r/$sub";
    }
    return _settingsService.redditCurrentTitle;
  }

  String? get redditWallpaperTitle =>
      _settingsService.redditWallpaperEnabled && _redditFile != null ? _settingsService.redditCurrentTitle : null;

  /// Photographer credit to display while the Unsplash slideshow is on screen.
  String? get slideshowAuthor =>
      _settingsService.unsplashSlideshowEnabled && _slideshowFile != null ? _settingsService.unsplashAuthor : null;

  ImageProvider? _wallpaper;
  int get wallpaperRevision => _wallpaperRevision;

  ImageProvider? get wallpaper => _wallpaper;

  File? get wallpaperVideoFile {
    final f = _resolveActiveVideoFile();
    return f != null && f.existsSync() ? f : null;
  }

  FLauncherGradient get gradient => FLauncherGradients.all.firstWhere(
    (gradient) => gradient.uuid == _settingsService.gradientUuid,
    orElse: () => FLauncherGradients.saintPetersburg,
  );

  WallpaperService(this._settingsService) : _wallpaper = null {
    _settingsService.addListener(_onSettingsChanged);
    _init();
  }

  (bool, int, int) _lastTimeBasedConfig = (false, 6, 18);
  (bool, int, int) get _timeBasedConfig => (
    _settingsService.timeBasedWallpaperEnabled,
    _settingsService.timeBasedDayStartHour,
    _settingsService.timeBasedNightStartHour,
  );
  // Slideshow settings that require restarting its timer when they change.
  (bool, int) _lastSlideshowConfig = (false, 0);
  (bool, int) get _slideshowConfig =>
      (_settingsService.unsplashSlideshowEnabled, _settingsService.unsplashIntervalMinutes);

  (bool, int, List<String>, String) _lastRedditConfig = (false, 0, [], '');
  (bool, int, List<String>, String) get _redditConfig => (
    _settingsService.redditWallpaperEnabled,
    _settingsService.redditIntervalMinutes,
    _settingsService.redditSubreddits,
    _settingsService.redditSort,
  );

  void _onSettingsChanged() {
    if (_timeBasedConfig != _lastTimeBasedConfig) {
      _lastTimeBasedConfig = _timeBasedConfig;
      _updateTimerState();
      _updateWallpaper();
    }
    final pluginUuid = _settingsService.wallpaperProviderUuid;
    if (_initialized && pluginUuid != _lastPluginUuid) {
      _lastPluginUuid = pluginUuid;
      _updatePluginState();
      _updateWallpaper(force: true);
    }
    if (_initialized && _slideshowConfig != _lastSlideshowConfig) {
      _lastSlideshowConfig = _slideshowConfig;
    _lastOpenverseConfig = _openverseConfig;
      _updateSlideshowState();
      _updateWallpaper(force: true);
    }
    if (_initialized && _openverseConfig != _lastOpenverseConfig) {
      _lastOpenverseConfig = _openverseConfig;
      _updateOpenverseState();
      _updateWallpaper(force: true);
    }
    if (_initialized && _redditConfig != _lastRedditConfig) {
      _lastRedditConfig = _redditConfig;
      // Debounce while enabled so toggling several subreddits in a row triggers
      // a single fetch instead of one per change.
      _redditDebounce?.cancel();
      if (_settingsService.redditWallpaperEnabled) {
        _redditDebounce = Timer(redditConfigDebounce, _updateRedditState);
      } else {
        _updateRedditState();
      }
      _updateWallpaper(force: true);
    }
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsChanged);
    _timer?.cancel();
    _slideshowTimer?.cancel();
    _openverseTimer?.cancel();
    _openverseTimer?.cancel();
    _redditTimer?.cancel();
    _redditDebounce?.cancel();
    _pluginTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final directory = await getApplicationDocumentsDirectory();
    _wallpaperFile = File("${directory.path}/wallpaper");
    _wallpaperDayFile = File("${directory.path}/wallpaper_day");
    _wallpaperNightFile = File("${directory.path}/wallpaper_night");
    _wallpaperVideoFile = File("${directory.path}/wallpaper_video");
    _wallpaperDayVideoFile = File("${directory.path}/wallpaper_day_video");
    _wallpaperNightVideoFile = File("${directory.path}/wallpaper_night_video");
    _slideshow = UnsplashSlideshow(Directory("${directory.path}/slideshow"));
    _slideshowFile = newestCachedImage(_slideshow.cacheDir);
    _openverseSlideshow = OpenverseSlideshow(Directory("${directory.path}/openverse_slideshow"));
    _openverseFile = newestCachedImage(_openverseSlideshow.cacheDir);
    _redditSlideshow = RedditSlideshow(Directory("${directory.path}/reddit_slideshow"));
    _redditFile = newestCachedImage(_redditSlideshow.cacheDir);
    _pluginWallpaperFile = File("${directory.path}/wallpaper_plugin");
    _initialized = true;

    _lastTimeBasedConfig = _timeBasedConfig;
    _lastSlideshowConfig = _slideshowConfig;
    _lastOpenverseConfig = _openverseConfig;
    _lastRedditConfig = _redditConfig;
    _lastPluginUuid = _settingsService.wallpaperProviderUuid;
    _updateWallpaper();
    _updateTimerState();
    _updateSlideshowState();
    _updateOpenverseState();
    _updateRedditState();
    _updatePluginState();
  }

  void _updateSlideshowState() {
    _slideshowTimer?.cancel();
    _slideshowTimer = null;
    if (!_settingsService.unsplashSlideshowEnabled) return;
    final interval = Duration(minutes: _settingsService.unsplashIntervalMinutes);
    _slideshowTimer = Timer.periodic(interval, (_) => _advanceSlideshow());
    final file = _slideshowFile;
    // Reuse the cached image after a reboot unless it is already due for a change.
    if (file == null || DateTime.now().difference(file.lastModifiedSync()) >= interval) {
      _advanceSlideshow();
    }
  }

  Future<void> _advanceSlideshow() async {
    final isDay = isDayTime(DateTime.now());
    final result = await _slideshow.next(
      isDay
          ? pickSlideshowFilter(_settingsService.unsplashDaySources, defaultDaySlideshowSources, _random)
          : pickSlideshowFilter(_settingsService.unsplashNightSources, defaultNightSlideshowSources, _random),
      _settingsService.unsplashAccessKey,
    );
    if (result == null || !_settingsService.unsplashSlideshowEnabled) return;
    final (file, author) = result;
    _slideshowFile = file;
    await _settingsService.setUnsplashAuthor(author);
    _updateWallpaper(force: true);
  }

  void _updateOpenverseState() {
    _openverseTimer?.cancel();
    _openverseTimer = null;
    if (!_settingsService.openverseSlideshowEnabled) return;
    final interval = Duration(minutes: _settingsService.openverseIntervalMinutes);
    _openverseTimer = Timer.periodic(interval, (_) => _advanceOpenverse());
    final file = _openverseFile;
    // Reuse the cached image after a reboot unless it is already due for a change.
    if (file == null ||
        !file.existsSync() ||
        DateTime.now().difference(file.lastModifiedSync()) >= interval) {
      _advanceOpenverse();
    }
  }

  Future<void> _advanceOpenverse() async {
    final result = await _openverseSlideshow.next(_settingsService.openverseQuery);
    if (result == null || !_settingsService.openverseSlideshowEnabled) return;
    final (file, author) = result;
    _openverseFile = file;
    await _settingsService.setUnsplashAuthor(author);
    _updateWallpaper(force: true);
  }

  void _updateRedditState() {
    _redditTimer?.cancel();
    _redditTimer = null;
    if (!_settingsService.redditWallpaperEnabled) return;
    final interval = Duration(minutes: _settingsService.redditIntervalMinutes);
    _redditTimer = Timer.periodic(interval, (_) => advanceRedditWallpaper());
    final file = _redditFile;
    if (file == null || DateTime.now().difference(file.lastModifiedSync()) >= interval) {
      advanceRedditWallpaper();
    }
  }

  Future<void> advanceRedditWallpaper() async {
    final result = await _redditSlideshow.next(
      subreddits: _settingsService.redditSubreddits,
      sort: RedditSort.fromKey(_settingsService.redditSort),
      clientId: _settingsService.redditClientId.isNotEmpty ? _settingsService.redditClientId : null,
      clientSecret: _settingsService.redditClientSecret.isNotEmpty ? _settingsService.redditClientSecret : null,
      random: _random,
    );
    if (result == null || !_settingsService.redditWallpaperEnabled) return;
    final (file, post) = result;
    _redditFile = file;
    await _settingsService.setRedditWallpaperInfo(title: post.title, author: post.author, subreddit: post.subreddit);
    _updateWallpaper(force: true);
  }

  void _updatePluginState() {
    _pluginTimer?.cancel();
    _pluginTimer = null;
    final uuid = _settingsService.wallpaperProviderUuid;
    if (uuid == null || !_initialized) {
      _pluginWallpaperVideoUri = null;
      return;
    }
    _pluginTimer = Timer.periodic(pluginWallpaperRefresh, (_) => _advancePluginWallpaper());
    final file = _pluginWallpaperFile;
    // Reuse the cached wallpaper after a reboot unless it is missing or already due for a change.
    if (file == null ||
        !file.existsSync() ||
        DateTime.now().difference(file.lastModifiedSync()) >= pluginWallpaperRefresh) {
      _advancePluginWallpaper();
    }
  }

  Future<void> _advancePluginWallpaper() async {
    final uuid = _settingsService.wallpaperProviderUuid;
    if (uuid == null || !_initialized) return;
    final wallpaper = await _channel.getPluginWallpaper(uuid);
    // The selection may have changed while the fetch was in flight.
    if (_settingsService.wallpaperProviderUuid != uuid) return;

    if (wallpaper.type == "video" && (wallpaper.uri?.isNotEmpty ?? false)) {
      _pluginWallpaperVideoUri = wallpaper.uri;
      _updateWallpaper(force: true);
      return;
    }
    if (wallpaper.type != "image" || (wallpaper.bytes?.isEmpty ?? true)) return;

    _pluginWallpaperVideoUri = null;
    final file = _pluginWallpaperFile;
    if (file == null) return;
    await file.writeAsBytes(wallpaper.bytes!, flush: true);
    _updateWallpaper(force: true);
  }

  void _updateTimerState() {
    final enabled = _settingsService.timeBasedWallpaperEnabled;
    if (enabled && (_timer == null || !_timer!.isActive)) {
      _timer = Timer.periodic(const Duration(minutes: 1), (_) => _updateWallpaper());
    } else if (!enabled && _timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  File? _resolveActiveVideoFile() {
    if (!isInitialized) return null;
    if (_settingsService.redditWallpaperEnabled) return null;
    if (_settingsService.unsplashSlideshowEnabled) return null;
<<<<<<< HEAD
    if (_settingsService.wallpaperProviderUuid != null) return null;
=======
    if (_settingsService.openverseSlideshowEnabled) return null;
>>>>>>> feature/openverse-slideshow

    final isDay = isDayTime(DateTime.now());
    final enabled = _settingsService.timeBasedWallpaperEnabled;

    if (enabled) {
      if (isDay && _wallpaperDayVideoFile.existsSync()) {
        return _wallpaperDayVideoFile;
      }
      if (!isDay && _wallpaperNightVideoFile.existsSync()) {
        return _wallpaperNightVideoFile;
      }
      if (_wallpaperVideoFile.existsSync()) {
        return _wallpaperVideoFile;
      }
    } else if (_wallpaperVideoFile.existsSync()) {
      return _wallpaperVideoFile;
    }
    return null;
  }

  bool get isInitialized => _initialized;

  /// Whether [now] falls in the day half of the time-based wallpaper split,
  /// driven by the user-configured start hours. Supports inverted ranges
  /// (day start after night start) by wrapping around midnight.
  bool isDayTime(DateTime now) {
    final hour = now.hour;
    final dayStart = _settingsService.timeBasedDayStartHour;
    final nightStart = _settingsService.timeBasedNightStartHour;
    if (dayStart == nightStart) {
      // Degenerate range: keep the literal "day starts at" semantics.
      return hour >= dayStart;
    }
    if (dayStart < nightStart) {
      return hour >= dayStart && hour < nightStart;
    }
    return hour >= dayStart || hour < nightStart;
  }

  void _updateWallpaper({bool force = false}) {
    final isDay = isDayTime(DateTime.now());
    final enabled = _settingsService.timeBasedWallpaperEnabled;

    final videoFile = _resolveActiveVideoFile();

    ImageProvider? newWallpaper;

    final slideshowFile = _slideshowFile;
    final redditFile = _redditFile;
<<<<<<< HEAD
    final pluginFile = _pluginWallpaperFile;
    final pluginVideoUri = pluginWallpaperVideoUri;
    if (pluginVideoUri != null) {
      // The plugin video background covers the screen instead of an image.
      newWallpaper = null;
    } else if (_settingsService.wallpaperProviderUuid != null && pluginFile != null && pluginFile.existsSync()) {
      newWallpaper = FileImage(pluginFile);
    } else if (_settingsService.redditWallpaperEnabled && redditFile != null && redditFile.existsSync()) {
=======
    final openverseFile = _openverseFile;
    if (_settingsService.redditWallpaperEnabled && redditFile != null && redditFile.existsSync()) {
>>>>>>> feature/openverse-slideshow
      newWallpaper = FileImage(redditFile);
    } else if (_settingsService.unsplashSlideshowEnabled && slideshowFile != null && slideshowFile.existsSync()) {
      newWallpaper = FileImage(slideshowFile);
    } else if (_settingsService.openverseSlideshowEnabled && openverseFile != null && openverseFile.existsSync()) {
      newWallpaper = FileImage(openverseFile);
    } else if (videoFile != null) {
      newWallpaper = null;
    } else if (enabled) {
      if (isDay && _wallpaperDayFile.existsSync()) {
        newWallpaper = FileImage(_wallpaperDayFile);
      } else if (!isDay && _wallpaperNightFile.existsSync()) {
        newWallpaper = FileImage(_wallpaperNightFile);
      } else if (_wallpaperFile.existsSync()) {
        newWallpaper = FileImage(_wallpaperFile); // Fallback
      }
    } else if (_wallpaperFile.existsSync()) {
      newWallpaper = FileImage(_wallpaperFile);
    }

    if (_wallpaper != newWallpaper || videoFile != null || force) {
      _wallpaper = newWallpaper;
      _wallpaperRevision++;
      notifyListeners();
    }
  }

  Future<void> pickWallpaper(File sourceFile) async {
    await _saveImage(sourceFile, _wallpaperFile);
  }

  Future<void> pickWallpaperFromUri(String sourceUri) async {
    if (sourceUri.startsWith('file://')) {
      final file = File(Uri.parse(sourceUri).toFilePath());
      if (await file.exists()) {
        await pickWallpaper(file);
        return;
      }
    }
    await _saveImageBytes(await _channel.loadContentUriImage(sourceUri), _wallpaperFile);
  }

  Future<void> pickWallpaperDay(File sourceFile) async {
    await _saveImage(sourceFile, _wallpaperDayFile);
  }

  Future<void> pickWallpaperDayFromUri(String sourceUri) async {
    if (sourceUri.startsWith('file://')) {
      final file = File(Uri.parse(sourceUri).toFilePath());
      if (await file.exists()) {
        await pickWallpaperDay(file);
        return;
      }
    }
    await _saveImageBytes(await _channel.loadContentUriImage(sourceUri), _wallpaperDayFile);
  }

  Future<void> pickWallpaperNight(File sourceFile) async {
    await _saveImage(sourceFile, _wallpaperNightFile);
  }

  Future<void> pickWallpaperNightFromUri(String sourceUri) async {
    if (sourceUri.startsWith('file://')) {
      final file = File(Uri.parse(sourceUri).toFilePath());
      if (await file.exists()) {
        await pickWallpaperNight(file);
        return;
      }
    }
    await _saveImageBytes(await _channel.loadContentUriImage(sourceUri), _wallpaperNightFile);
  }

  Future<void> pickVideoWallpaper(File sourceFile) async {
    await _saveVideo(sourceFile, _wallpaperVideoFile);
  }

  Future<void> pickVideoWallpaperDay(File sourceFile) async {
    await _saveVideo(sourceFile, _wallpaperDayVideoFile);
  }

  Future<void> pickVideoWallpaperNight(File sourceFile) async {
    await _saveVideo(sourceFile, _wallpaperNightVideoFile);
  }

  Future<void> _saveImage(File sourceFile, File targetFile) async {
    if (_settingsService.redditWallpaperEnabled) {
      await _settingsService.setRedditWallpaperEnabled(false);
    }
    if (_settingsService.unsplashSlideshowEnabled) {
      await _settingsService.setUnsplashSlideshowEnabled(false);
    }
    await _replacePairedVideo(targetFile);

    final readStream = sourceFile.openRead();
    final writeStream = targetFile.openWrite();
    await readStream.cast<List<int>>().pipe(writeStream);

    await _refreshImageWallpaper(targetFile);
  }

  Future<void> _saveImageBytes(Uint8List imageBytes, File targetFile) async {
    if (imageBytes.isEmpty) {
      throw StateError('Unable to read the selected image');
    }

    if (_settingsService.redditWallpaperEnabled) {
      await _settingsService.setRedditWallpaperEnabled(false);
    }
    if (_settingsService.unsplashSlideshowEnabled) {
      await _settingsService.setUnsplashSlideshowEnabled(false);
    }

    await _replacePairedVideo(targetFile);
    await targetFile.writeAsBytes(imageBytes, flush: true);

    await _refreshImageWallpaper(targetFile);
  }

  Future<void> _replacePairedVideo(File targetFile) async {
    // Setting an image means the user no longer wants a video wallpaper, so
    // remove all video wallpaper files (including unrelated ones like the
    // general wallpaper_video when setting wallpaper_day) to prevent stale
    // video playback after switching.
    await cleanVideoWallpaperFiles();
  }

  Future<void> _refreshImageWallpaper(File targetFile) async {
    await FileImage(targetFile).evict();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();

    _updateWallpaper(force: true);
  }

  Future<void> _saveVideo(File sourceFile, File targetVideoFile) async {
    final pairedImage = _pairedImageForVideo(targetVideoFile);
    if (pairedImage != null && await pairedImage.exists()) {
      await pairedImage.delete();
    }

    if (_settingsService.redditWallpaperEnabled) {
      await _settingsService.setRedditWallpaperEnabled(false);
    }
    if (_settingsService.unsplashSlideshowEnabled) {
      await _settingsService.setUnsplashSlideshowEnabled(false);
    }

    final readStream = sourceFile.openRead();
    final writeStream = targetVideoFile.openWrite();
    await readStream.cast<List<int>>().pipe(writeStream);

    _updateWallpaper(force: true);
  }

  File? _pairedImageForVideo(File videoFile) {
    if (videoFile.path == _wallpaperVideoFile.path) return _wallpaperFile;
    if (videoFile.path == _wallpaperDayVideoFile.path) return _wallpaperDayFile;
    if (videoFile.path == _wallpaperNightVideoFile.path) return _wallpaperNightFile;
    return null;
  }

  Future<void> setGradient(FLauncherGradient fLauncherGradient) async {
    await cleanImageWallpaperFiles();
    await cleanVideoWallpaperFiles();

    if (_settingsService.redditWallpaperEnabled) {
      await _settingsService.setRedditWallpaperEnabled(false);
    }
    if (_settingsService.unsplashSlideshowEnabled) {
      await _settingsService.setUnsplashSlideshowEnabled(false);
    }

    await _settingsService.setGradientUuid(fLauncherGradient.uuid);
    // Drop the in-memory wallpaper provider so the gradient is shown instead of
    // the (now deleted) image/video file. _updateWallpaper notifies listeners.
    _updateWallpaper(force: true);
  }

  // Cleaning methods

  Future<void> cleanVideoWallpaperFiles() async {
    if (await _wallpaperVideoFile.exists()) {
      await _wallpaperVideoFile.delete();
    }

    if (await _wallpaperDayVideoFile.exists()) {
      await _wallpaperDayVideoFile.delete();
    }

    if (await _wallpaperNightVideoFile.exists()) {
      await _wallpaperNightVideoFile.delete();
    }
  }

  Future<void> cleanImageWallpaperFiles() async {
    if (await _wallpaperFile.exists()) {
      await _wallpaperFile.delete();
    }

    if (await _wallpaperDayFile.exists()) {
      await _wallpaperDayFile.delete();
    }

    if (await _wallpaperNightFile.exists()) {
      await _wallpaperNightFile.delete();
    }
  }
}
