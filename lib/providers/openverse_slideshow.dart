import 'dart:convert';
import 'dart:io';

import 'package:arclauncher/providers/unsplash_slideshow.dart' show pruneCache, slideshowMaxCachedFiles;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// How many image urls one Openverse API call fills the queue with. Batching
/// keeps the anonymous rate limit comfortable: one list request per
/// [openverseBatchSize] wallpapers instead of one per wallpaper.
const int openverseBatchSize = 20;

class OpenverseImage {
  final String id;
  final String imageUrl;
  final String creator;

  const OpenverseImage(this.id, this.imageUrl, this.creator);

  factory OpenverseImage.fromJson(Map<String, dynamic> json) => OpenverseImage(
        json['id'] as String,
        json['url'] as String,
        (json['creator'] as String?) ?? '',
      );
}

/// Openverse (api.openverse.org, MIT-licensed API, CC-licensed content)
/// slideshow source. Unlike Unsplash it needs no access key.
class OpenverseSlideshow {
  final Directory cacheDir;
  final http.Client _client;
  final List<OpenverseImage> _queue = [];
  int _page = 1;

  OpenverseSlideshow(this.cacheDir, {http.Client? client}) : _client = client ?? http.Client();

  /// Downloads the next CC-licensed Openverse image for [query] into
  /// [cacheDir] and prunes older files. Returns the saved file and its
  /// creator, or null on any failure (the caller keeps the current wallpaper).
  Future<(File, String)?> next(String query) async {
    if (query.trim().isEmpty) return null;
    try {
      if (_queue.isEmpty && !await _fillQueue(query)) return null;

      final image = _queue.removeAt(0);
      final response = await _client.get(Uri.parse(image.imageUrl));
      // A dead provider link only costs this tick; the queue advances.
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) return null;

      await cacheDir.create(recursive: true);
      // Write to a temp name first so a half-written file is never displayed.
      final tmp = File("${cacheDir.path}/${image.id}.part");
      await tmp.writeAsBytes(response.bodyBytes, flush: true);
      final file = await tmp.rename("${cacheDir.path}/${image.id}.jpg");
      await pruneCache(cacheDir, keep: slideshowMaxCachedFiles);
      return (file, image.creator.isEmpty ? 'Openverse' : image.creator);
    } catch (e) {
      debugPrint("Openverse slideshow: $e");
      return null;
    }
  }

  /// Fetches one page of [openverseBatchSize] results into the queue. When a
  /// page beyond the first comes back empty, the search wraps to page 1 so
  /// the next call starts over instead of stalling.
  Future<bool> _fillQueue(String query) async {
    final response = await _client.get(Uri.https('api.openverse.org', '/v1/images/', {
      'q': query,
      'page_size': '$openverseBatchSize',
      'page': '$_page',
      'license_type': 'all-cc',
      'aspect_ratio': 'wide',
      'mature': 'false',
    }));
    if (response.statusCode != 200) return false;
    final results = (jsonDecode(response.body) as Map<String, dynamic>)['results'] as List<dynamic>;
    _queue.addAll(
      results
          .map((r) => OpenverseImage.fromJson(r as Map<String, dynamic>))
          .where((image) => image.imageUrl.startsWith('http')),
    );
    if (_queue.isEmpty) {
      if (_page > 1) {
        _page = 1;
        return _fillQueue(query);
      }
      return false;
    }
    _page++;
    return true;
  }
}
