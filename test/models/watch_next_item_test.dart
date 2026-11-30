import 'package:arclauncher/models/watch_next_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('episode metadata survives the platform map and round trip', () {
    final item = WatchNextItem.fromMap({
      'id': 1,
      'title': 'Example series',
      'description': 'Plot summary',
      'episodeTitle': 'Episode title',
      'seasonNumber': '2',
      'episodeNumber': '4',
    });
    expect(item.metadataLabel('Moonfin'), 'Moonfin · S2 E4 · Episode title');
    expect(item.description, 'Plot summary');
    expect(WatchNextItem.fromMap(item.toMap()).toMap(), item.toMap());
  });

  test(
    'movie duplicates have different source labels without fake episodes',
    () {
      final item = WatchNextItem(id: 1, title: 'Example movie');
      expect(item.metadataLabel('Moonfin'), 'Moonfin');
      expect(item.metadataLabel('Prime Video'), 'Prime Video');
      expect(item.episodeLabel, isEmpty);
    },
  );

  test('handles specials and non-numeric display numbers', () {
    expect(
      WatchNextItem.fromMap({
        'seasonNumber': 0,
        'episodeNumber': '12A',
      }).episodeLabel,
      'S0 E12A',
    );
  });

  test('handles partial metadata and suppresses duplicate episode titles', () {
    expect(
      WatchNextItem(
        id: 1,
        title: 'Show',
        episodeTitle: 'Show',
        seasonNumber: ' ',
        episodeNumber: '4',
      ).episodeLabel,
      'E4',
    );
    expect(
      WatchNextItem(
        id: 2,
        title: 'Show',
        episodeTitle: 'Episode title',
      ).metadataLabel(null),
      'Episode title',
    );
    expect(
      WatchNextItem(id: 3, title: 'Show', seasonNumber: '2').episodeLabel,
      'S2',
    );
  });

  test('unknown app names do not expose package IDs or produce separators', () {
    final item = WatchNextItem(
      id: 1,
      title: 'Movie',
      packageName: 'com.example',
    );
    expect(item.metadataLabel(null), isEmpty);
    expect(item.metadataLabel('  '), isEmpty);
    expect(item.metadataLabel('  Moonfin  '), 'Moonfin');
  });
}
