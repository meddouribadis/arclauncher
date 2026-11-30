import 'dart:typed_data';

import 'package:arclauncher/providers/watch_next_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

import '../mocks.mocks.dart';

void main() {
  const poster = 'content://test/primary';
  const thumbnail = 'content://test/thumbnail';

  testWidgets('uses a thumbnail while retrying the primary poster', (tester) async {
    final channel = MockFLauncherChannel();
    when(channel.checkWatchNextPermission()).thenAnswer((_) async => true);
    when(channel.getWatchNextItems()).thenAnswer((_) async => [
          {'id': 1, 'title': 'Episode', 'posterUri': poster, 'thumbnailUri': thumbnail},
        ]);

    final primaryBytes = Uint8List.fromList([1]);
    final fallbackBytes = Uint8List.fromList([2]);
    int requests = 0;
    when(channel.loadWatchNextImage(poster)).thenAnswer((_) async {
      requests++;
      return requests == 1 ? Uint8List(0) : primaryBytes;
    });
    when(channel.loadWatchNextImage(thumbnail)).thenAnswer((_) async => fallbackBytes);

    final service = WatchNextService(channel);
    try {
      await tester.pump();
      final item = service.items.single;
      expect(service.getPosterUriForItem(item), thumbnail);
      expect(service.getCachedPoster(thumbnail), fallbackBytes);
      expect(requests, 1);

      await tester.pump(const Duration(seconds: 8));
      expect(service.getPosterUriForItem(item), poster);
      expect(service.getCachedPoster(poster), primaryBytes);
      expect(requests, 2);
    } finally {
      service.dispose();
    }
  });

  testWidgets('restores an item hidden after a temporary poster failure', (tester) async {
    final channel = MockFLauncherChannel();
    final settings = MockSettingsService();
    when(settings.watchNextHideProgramsWithoutImages).thenReturn(true);
    when(settings.watchNextExcludedPackages).thenReturn([]);
    when(settings.watchNextMaxItems).thenReturn(0);
    when(channel.checkWatchNextPermission()).thenAnswer((_) async => true);
    when(channel.getWatchNextItems()).thenAnswer((_) async => [
          {'id': 1, 'title': 'Episode', 'posterUri': poster},
        ]);

    int requests = 0;
    when(channel.loadWatchNextImage(poster)).thenAnswer((_) async {
      requests++;
      return requests == 1 ? Uint8List(0) : Uint8List.fromList([1]);
    });

    final service = WatchNextService(channel, settingsService: settings);
    try {
      await tester.pump();
      expect(service.items, isEmpty);

      await tester.pump(const Duration(seconds: 8));
      expect(service.items.single.title, 'Episode');
      expect(requests, 2);
    } finally {
      service.dispose();
    }
  });
}
