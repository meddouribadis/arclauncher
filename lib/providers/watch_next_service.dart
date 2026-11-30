/*
 * FLauncher
 * Copyright (C) 2021 Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:arclauncher/flauncher_channel.dart';
import 'package:arclauncher/models/watch_next_item.dart';
import 'package:arclauncher/providers/settings_service.dart';

class WatchNextService extends ChangeNotifier {
  final FLauncherChannel _fLauncherChannel;
  final SettingsService? _settingsService;

  final int _recommendationSeed = Random().nextInt(1 << 30);

  List<WatchNextItem> _allRawItems = [];
  List<WatchNextItem> _items = [];
  bool _isLoading = false;
  StreamSubscription<void>? _providerChanges;
  bool _pendingProviderRefresh = false;
  bool _hasPermission = false;
  int _activeHeroIndex = 0;
  final Map<String, Uint8List> _posterCache = {};
  final Set<String> _loadingPosters = {};
  final Set<String> _failedPosters = {};
  final Map<String, int> _posterRetryCounts = {};
  Timer? _refreshTimer;
  Timer? _posterNotifyDebounce;
  Timer? _posterRetryTimer;
  bool _isRetryingPosters = false;
  bool _disposed = false;
  static const int _maxParallelPosterLoads = 2;
  static const int _maxPosterRetries = 3;
  static const Duration _posterRetryDelay = Duration(seconds: 8);

  List<WatchNextItem> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasPermission => _hasPermission;
  bool get hasItems => _items.isNotEmpty;
  bool get hasVisibleSection => (!_hasPermission || _items.isNotEmpty);
  int get activeHeroIndex => _activeHeroIndex;
  WatchNextItem? get activeHeroItem =>
      _items.isNotEmpty && _activeHeroIndex < _items.length ? _items[_activeHeroIndex] : null;

  Set<String> get availablePackageNames {
    return _allRawItems
        .map((item) => item.packageName)
        .whereType<String>()
        .where((pkg) => pkg.trim().isNotEmpty)
        .toSet();
  }

  String? getPosterUriForItem(WatchNextItem? item) {
    if (item == null) return null;
    for (final uri in item.imageUris) {
      if (!_failedPosters.contains(uri)) return uri;
    }
    return 'placeholder://${item.id}';
  }

  bool itemHasImage(WatchNextItem item) =>
      item.imageUris.any((uri) => !_failedPosters.contains(uri));

  void setActiveHeroIndex(int index) {
    if (_items.isEmpty) return;
    final clamped = index.clamp(0, _items.length - 1);
    if (_activeHeroIndex != clamped) {
      _activeHeroIndex = clamped;
      _ensureActiveHeroImageLoaded();
      notifyListeners();
    }
  }

  void nextHeroItem() {
    if (_items.isEmpty) return;
    final next = (_activeHeroIndex + 1) % _items.length;
    setActiveHeroIndex(next);
  }

  void prevHeroItem() {
    if (_items.isEmpty) return;
    final prev = (_activeHeroIndex - 1 + _items.length) % _items.length;
    setActiveHeroIndex(prev);
  }

  void _ensureActiveHeroImageLoaded() {
    final item = activeHeroItem;
    if (item != null) {
      final uri = getPosterUriForItem(item);
      ensurePosterLoaded(uri);
    }
  }

  WatchNextService(this._fLauncherChannel, {SettingsService? settingsService, Stream<void>? changes})
      : _settingsService = settingsService {
    _settingsService?.addListener(_onSettingsChanged);
    _providerChanges = changes?.listen((_) => unawaited(_refreshItems(reloadArtwork: true)),
        onError: (Object error) => debugPrint("TV provider events unavailable: $error"));
    _init();
  }

  void _onSettingsChanged() {
    _applyFilterAndNotify();
  }

  void _init() async {
    await refreshPermissionAndItems();
    if (_disposed) return;
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      _posterRetryCounts.clear();
      refreshPermissionAndItems();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_providerChanges?.cancel());
    _settingsService?.removeListener(_onSettingsChanged);
    _refreshTimer?.cancel();
    _posterNotifyDebounce?.cancel();
    _posterRetryTimer?.cancel();
    super.dispose();
  }

  Future<void> checkPermission() async {
    try {
      _hasPermission = await _fLauncherChannel.checkWatchNextPermission();
    } catch (e) {
      debugPrint('WatchNext: Error checking permission: $e');
      _hasPermission = false;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> requestPermission() async {
    try {
      await _fLauncherChannel.requestWatchNextPermission();
    } catch (e) {
      debugPrint('WatchNext: Error requesting permission: $e');
    }
  }

  Future<void> forceRefresh() async {
    _posterCache.clear();
    _failedPosters.clear();
    _posterRetryCounts.clear();
    _posterRetryTimer?.cancel();
    await refreshPermissionAndItems();
  }

  Future<void> refreshPermissionAndItems() async {
    await checkPermission();
    if (_disposed) return;
    if (_hasPermission) {
      await refreshItems();
    } else {
      _allRawItems = [];
      _items = [];
      notifyListeners();
    }
  }

  Future<void> refreshItems() => _refreshItems();

  Future<void> _refreshItems({bool reloadArtwork = false}) async {
    if (_disposed) return;
    if (_isLoading) {
      _pendingProviderRefresh = _pendingProviderRefresh || reloadArtwork;
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      if (!_hasPermission) {
        await checkPermission();
        if (_disposed) return;
        if (!_hasPermission) {
          _allRawItems = [];
          _items = [];
          return;
        }
      }

      final results = await _fLauncherChannel.getWatchNextItems();
      if (_disposed) return;
      _allRawItems = results.map((map) => WatchNextItem.fromMap(map)).toList();
      if (reloadArtwork) _posterRetryCounts.clear();
      _applyFilterAndNotify();
      unawaited(_preloadInitialPosters(reloadArtwork: reloadArtwork));
      _scheduleFailedPosterRetry();
    } catch (e) {
      debugPrint('WatchNext: Error loading items: $e');
      _allRawItems = [];
      _items = [];
    } finally {
      _isLoading = false;
      if (!_disposed) {
        notifyListeners();
        if (_pendingProviderRefresh) {
          _pendingProviderRefresh = false;
          unawaited(_refreshItems(reloadArtwork: true));
        }
      }
    }
  }

  Iterable<WatchNextItem> _mixedRecommendations(List<WatchNextItem> items) sync* {
    final byApp = <String, List<WatchNextItem>>{};
    for (final item in items) {
      byApp.putIfAbsent(item.packageName ?? '', () => []).add(item);
    }
    final apps = byApp.keys.toList()
      ..sort((a, b) {
        final order = Object.hash(_recommendationSeed, a)
            .compareTo(Object.hash(_recommendationSeed, b));
        return order == 0 ? a.compareTo(b) : order;
      });
    final queues = Queue<Queue<WatchNextItem>>();
    for (final app in apps) {
      final cards = byApp[app]!
        ..sort((a, b) {
          final order = Object.hash(_recommendationSeed, a.id)
              .compareTo(Object.hash(_recommendationSeed, b.id));
          return order == 0 ? a.id.compareTo(b.id) : order;
        });
      queues.add(Queue.of(cards));
    }
    while (queues.isNotEmpty) {
      final cards = queues.removeFirst();
      yield cards.removeFirst();
      if (cards.isNotEmpty) queues.addLast(cards);
    }
  }

  void _applyFilterAndNotify() {
    final excluded = _settingsService?.watchNextExcludedPackages ?? const [];
    final hideWithoutImages = _settingsService?.watchNextHideProgramsWithoutImages ?? false;
    final maxItems = _settingsService?.watchNextMaxItems ?? 0;
    final filtered = _allRawItems.where((item) {
      final pkg = item.packageName;
      if (pkg != null && excluded.contains(pkg)) {
        return false;
      }
      if (hideWithoutImages && !itemHasImage(item)) {
        return false;
      }
      return true;
    }).toList();

    // Android assigns negative IDs to PreviewPrograms. Supplement the
    // recommendation row with history only for apps missing after filtering.
    final recommendations = filtered.where((item) => item.id < 0).toList();
    Iterable<WatchNextItem> ordered = filtered;
    if (recommendations.isNotEmpty) {
      final recommendedApps = recommendations.map((item) => item.packageName).toSet();
      ordered = _mixedRecommendations([
        ...recommendations,
        ...filtered.where((item) => item.id >= 0 &&
            !recommendedApps.contains(item.packageName)),
      ]);
    }
    final limit = maxItems > 0 ? maxItems : 50;
    final activeId = activeHeroItem?.id;
    _items = ordered.take(limit).toList();
    final activeIndex = _items.indexWhere((item) => item.id == activeId);
    if (activeIndex >= 0) _activeHeroIndex = activeIndex;

    if (_activeHeroIndex >= _items.length) {
      _activeHeroIndex = 0;
    }
    _ensureActiveHeroImageLoaded();
    notifyListeners();
  }

  Future<void> _preloadInitialPosters({required bool reloadArtwork}) {
    final pendingUris = _items
        .map((item) => getPosterUriForItem(item))
        .whereType<String>()
        .where((uri) => reloadArtwork || !_posterCache.containsKey(uri))
        .toSet()
        .toList(growable: false);
    return _loadPosterBatch(pendingUris, reloadArtwork: reloadArtwork);
  }

  Future<void> _loadPosterBatch(List<String> pendingUris, {bool reloadArtwork = false}) async {
    if (pendingUris.isEmpty) return;
    int nextIndex = 0;
    Future<void> worker() async {
      while (!_disposed && nextIndex < pendingUris.length) {
        final uri = pendingUris[nextIndex++];
        if (uri.startsWith('placeholder://')) {
          ensurePosterLoaded(uri);
        } else {
          await _loadPosterImage(uri, reloadArtwork: reloadArtwork);
        }
      }
    }

    final workers = List.generate(
      _maxParallelPosterLoads,
      (_) => worker(),
    );
    await Future.wait(workers);
  }

  void ensurePosterLoaded(String? uri) {
    if (_disposed || uri == null || _posterCache.containsKey(uri) ||
        _failedPosters.contains(uri) || _loadingPosters.contains(uri)) {
      return;
    }
    if (uri.startsWith('placeholder://')) {
      final id = int.tryParse(uri.replaceFirst('placeholder://', ''));
      WatchNextItem? found;
      for (final it in _items) {
        if (it.id == id) {
          found = it;
          break;
        }
      }
      if (found != null) {
        _loadPlaceholderForItem(found);
      }
      return;
    }
    unawaited(_loadPosterImage(uri));
  }

  Future<void> _loadPosterImage(String uri, {bool reloadArtwork = false}) async {
    if (_disposed || (!reloadArtwork && _posterCache.containsKey(uri)) || _loadingPosters.contains(uri)) {
      return;
    }
    _loadingPosters.add(uri);
    try {
      final imageBytes = await (reloadArtwork
              ? _fLauncherChannel.loadContentUriImage(uri)
              : _fLauncherChannel.loadWatchNextImage(uri))
          .timeout(const Duration(seconds: 10));

      if (_disposed) return;
      if (imageBytes.isNotEmpty) {
        _posterCache[uri] = imageBytes;
        final wasFailed = _failedPosters.remove(uri);
        _posterRetryCounts.remove(uri);
        if (wasFailed && (_settingsService?.watchNextHideProgramsWithoutImages ?? false)) {
          _applyFilterAndNotify();
        } else {
          _schedulePosterCacheNotification();
        }
      } else {
        _handlePosterFailure(uri);
      }
    } catch (_) {
      if (!_disposed) _handlePosterFailure(uri);
    } finally {
      _loadingPosters.remove(uri);
    }
  }

  void _handlePosterFailure(String uri) {
    if (_failedPosters.add(uri)) {
      final needsRefilter = _settingsService?.watchNextHideProgramsWithoutImages ?? false;
      if (needsRefilter) _applyFilterAndNotify();
      for (final item in _items.where((item) => item.imageUris.contains(uri))) {
        ensurePosterLoaded(getPosterUriForItem(item));
      }
      _schedulePosterCacheNotification();
    }
    _scheduleFailedPosterRetry();
  }

  void _scheduleFailedPosterRetry() {
    if (_disposed || _isRetryingPosters || (_posterRetryTimer?.isActive ?? false)) return;
    if (_failedPosters.every((uri) => (_posterRetryCounts[uri] ?? 0) >= _maxPosterRetries)) return;

    _posterRetryTimer = Timer(_posterRetryDelay, () async {
      _isRetryingPosters = true;
      try {
        final currentUris = _allRawItems.expand((item) => item.imageUris).toSet();
        _failedPosters.retainAll(currentUris);
        _posterRetryCounts.removeWhere((uri, _) => !currentUris.contains(uri));
        final pending = _failedPosters
            .where((uri) => (_posterRetryCounts[uri] ?? 0) < _maxPosterRetries)
            .toList();
        for (final uri in pending) {
          _posterRetryCounts.update(uri, (count) => count + 1, ifAbsent: () => 1);
        }
        await _loadPosterBatch(pending);
      } finally {
        _isRetryingPosters = false;
        _scheduleFailedPosterRetry();
      }
    });
  }

  void _loadPlaceholderForItem(WatchNextItem item) {
    final key = 'placeholder://${item.id}';
    if (_posterCache.containsKey(key) || _loadingPosters.contains(key)) return;
    _loadingPosters.add(key);
    unawaited(() async {
      try {
        final bytes = await _generatePlaceholder(item);
        if (!_disposed && bytes != null && bytes.isNotEmpty) {
          _posterCache[key] = bytes;
          _schedulePosterCacheNotification();
        }
      } catch (e) {
        debugPrint('WatchNext: Error generating placeholder: $e');
      } finally {
        _loadingPosters.remove(key);
      }
    }());
  }

  Future<Uint8List?> _generatePlaceholder(WatchNextItem item) async {
    const width = 640.0;
    const height = 360.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, width, height));

    // Background gradient (rich cinematic dark palette)
    final bgPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        const Offset(width, height),
        const [
          Color(0xFF1E2433),
          Color(0xFF0F121A),
        ],
      );
    canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), bgPaint);

    // Subtle radial glow in upper center
    final glowPaint = Paint()
      ..shader = ui.Gradient.radial(
        const Offset(width / 2, height * 0.38),
        width * 0.45,
        const [
          Color(0x24FFFFFF),
          Color(0x00000000),
        ],
      );
    canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), glowPaint);

    // Fetch and draw app icon if available
    bool drewIcon = false;
    if (item.packageName != null && item.packageName!.isNotEmpty) {
      try {
        final iconBytes = await _fLauncherChannel.getApplicationIcon(item.packageName!);
        if (iconBytes.isNotEmpty) {
          final codec = await ui.instantiateImageCodec(iconBytes);
          final frame = await codec.getNextFrame();
          final iconImage = frame.image;

          const iconSize = 76.0;
          const iconLeft = (width - iconSize) / 2;
          const iconTop = 72.0;
          final iconRect = Rect.fromLTWH(iconLeft, iconTop, iconSize, iconSize);

          final shadowPaint = Paint()
            ..color = const Color(0x66000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
          canvas.drawRRect(
            RRect.fromRectAndRadius(iconRect.shift(const Offset(0, 4)), const Radius.circular(18)),
            shadowPaint,
          );

          canvas.save();
          canvas.clipRRect(RRect.fromRectAndRadius(iconRect, const Radius.circular(16)));
          canvas.drawImageRect(
            iconImage,
            Rect.fromLTWH(0, 0, iconImage.width.toDouble(), iconImage.height.toDouble()),
            iconRect,
            Paint()..filterQuality = FilterQuality.medium,
          );
          canvas.restore();
          drewIcon = true;
        }
      } catch (_) {}
    }

    if (!drewIcon) {
      final iconPaint = Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(const Offset(width / 2, 110), 34, iconPaint);

      final path = Path()
        ..moveTo(width / 2 - 9, 97)
        ..lineTo(width / 2 + 15, 110)
        ..lineTo(width / 2 - 9, 123)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0x55FFFFFF));
    }

    // Program title
    final titleSpan = TextSpan(
      text: item.title,
      style: const TextStyle(
        color: Color(0xEEFFFFFF),
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    );
    final titlePainter = TextPainter(
      text: titleSpan,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '...',
    )..layout(maxWidth: width - 80);

    final titleX = (width - titlePainter.width) / 2;
    const titleY = 175.0;
    titlePainter.paint(canvas, Offset(titleX, titleY));

    // Program description
    if (item.description != null && item.description!.trim().isNotEmpty) {
      final descSpan = TextSpan(
        text: item.description!.trim(),
        style: const TextStyle(
          color: Color(0x88FFFFFF),
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
      );
      final descPainter = TextPainter(
        text: descSpan,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '...',
      )..layout(maxWidth: width - 100);

      final descX = (width - descPainter.width) / 2;
      final descY = titleY + titlePainter.height + 8;
      descPainter.paint(canvas, Offset(descX, descY));
    }

    // Subtle edge border
    final borderPaint = Paint()
      ..color = const Color(0x18FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRect(const Rect.fromLTWH(0.5, 0.5, width - 1, height - 1), borderPaint);

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  void _schedulePosterCacheNotification() {
    if (_disposed || (_posterNotifyDebounce?.isActive ?? false)) {
      return;
    }
    _posterNotifyDebounce = Timer(const Duration(milliseconds: 80), notifyListeners);
  }

  Uint8List? getCachedPoster(String? uri) {
    if (uri == null) return null;
    return _posterCache[uri];
  }

  bool hasPosterLoadFailed(String? uri) {
    if (uri == null) return false;
    return _failedPosters.contains(uri);
  }

  Future<void> launchItem(WatchNextItem item) async {
    debugPrint('WatchNext: Launching item: ${item.title}');
    debugPrint('WatchNext: packageName=${item.packageName}, contentId=${item.contentId}, intentUri=${item.intentUri}');

    if (item.packageName == null && item.intentUri == null) {
      debugPrint('WatchNext: Cannot launch - no package name or intent URI');
      return;
    }

    await _fLauncherChannel.launchWatchNextItem(
      item.packageName,
      item.contentId,
      item.intentUri,
    );
  }
}
