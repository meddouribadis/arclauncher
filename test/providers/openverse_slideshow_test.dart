import 'dart:convert';
import 'dart:io';

import 'package:arclauncher/providers/openverse_slideshow.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _imageJson(String id, {String creator = 'Jane Doe'}) => {
      'id': id,
      'url': 'https://example.com/$id.jpg',
      'creator': creator,
    };

http.Response _listResponse(List<dynamic> results) => http.Response(
      jsonEncode({'result_count': results.length, 'results': results}),
      200,
    );

void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('openverse_test'));
  tearDown(() async => dir.delete(recursive: true));

  test("parses an image with a missing creator", () {
    final image = OpenverseImage.fromJson({'id': 'a', 'url': 'https://x/y.jpg'});
    expect(image.imageUrl, 'https://x/y.jpg');
    expect(image.creator, '');
  });

  test("downloads a queued image and batches one API call per batch", () async {
    var listCalls = 0;
    final client = MockClient((request) async {
      if (request.url.host == 'api.openverse.org') {
        listCalls++;
        expect(request.url.queryParameters['q'], 'nature landscape');
        expect(request.url.queryParameters['license_type'], 'all-cc');
        return _listResponse([_imageJson('a'), _imageJson('b')]);
      }
      expect(request.url.toString(), endsWith('.jpg'));
      return http.Response.bytes([1, 2, 3], 200);
    });
    final slideshow = OpenverseSlideshow(dir, client: client);

    final first = await slideshow.next('nature landscape');
    expect(first!.$1.path, endsWith('a.jpg'));
    expect(first.$2, 'Jane Doe');
    expect(listCalls, 1);

    final second = await slideshow.next('nature landscape');
    expect(second!.$1.path, endsWith('b.jpg'));
    // Still one list call: the second image comes from the queue.
    expect(listCalls, 1);

    final third = await slideshow.next('nature landscape');
    expect(third!.$1.path, endsWith('a.jpg'));
    expect(listCalls, 2);
  });

  test("an empty page beyond the first wraps back to page one", () async {
    var listCalls = 0;
    final client = MockClient((request) async {
      if (request.url.host == 'api.openverse.org') {
        listCalls++;
        final page = request.url.queryParameters['page'];
        if (page == '1') return _listResponse([_imageJson('a')]);
        return _listResponse([]);
      }
      return http.Response.bytes([1, 2, 3], 200);
    });
    final slideshow = OpenverseSlideshow(dir, client: client);

    expect((await slideshow.next('query'))!.$1.path, endsWith('a.jpg'));
    expect(listCalls, 1);

    // The queue is empty and the next page (2) is empty: wraps to page 1.
    expect((await slideshow.next('query'))!.$1.path, endsWith('a.jpg'));
    expect(listCalls, 3);
  });

  test("returns null without a query and keeps the caller's wallpaper", () async {
    final slideshow = OpenverseSlideshow(dir, client: MockClient((_) async => http.Response('', 500)));
    expect(await slideshow.next('   '), isNull);
  });

  test("a dead provider link costs one tick and the queue advances", () async {
    var listCalls = 0;
    final client = MockClient((request) async {
      if (request.url.host == 'api.openverse.org') {
        listCalls++;
        return _listResponse([_imageJson('dead'), _imageJson('alive')]);
      }
      if (request.url.pathSegments.last == 'dead.jpg') {
        return http.Response('gone', 404);
      }
      return http.Response.bytes([9], 200);
    });
    final slideshow = OpenverseSlideshow(dir, client: client);

    expect(await slideshow.next('query'), isNull);
    expect((await slideshow.next('query'))!.$1.path, endsWith('alive.jpg'));
    expect(listCalls, 1);
  });
}
