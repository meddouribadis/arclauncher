import 'dart:io';

import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

/// Usage: dart timeline_capture.dart <ws-uri> <seconds> <keys-command>
/// Records the timeline while running the shell command, then prints the slowest events.
Future<void> main(List<String> args) async {
  final service = await vmServiceConnectUri(args[0]);
  await service.setVMTimelineFlags(['Embedder', 'Dart', 'GC']);
  await service.clearVMTimeline();
  final keys = Process.run('bash', ['-c', args[2]]);
  await Future<void>.delayed(Duration(seconds: int.parse(args[1])));
  await keys;
  final timeline = await service.getVMTimeline();
  await service.setVMTimelineFlags([]);
  await service.dispose();

  final threads = <int, String>{};
  final begins = <String, List<Map<String, dynamic>>>{};
  final durations = <(String, String, int)>[];
  for (final e in timeline.traceEvents!) {
    final j = e.json!;
    final tid = j['tid'] as int? ?? 0;
    if (j['ph'] == 'M' && j['name'] == 'thread_name') {
      threads[tid] = (j['args'] as Map)['name'] as String;
    }
  }
  for (final e in timeline.traceEvents!) {
    final j = e.json!;
    final tid = j['tid'] as int? ?? 0;
    final name = j['name'] as String? ?? '';
    final thread = threads[tid] ?? '$tid';
    switch (j['ph']) {
      case 'X':
        durations.add((thread, name, (j['dur'] as num).toInt()));
      case 'B':
        begins.putIfAbsent('$tid', () => []).add(j);
      case 'E':
        final stack = begins['$tid'];
        if (stack != null && stack.isNotEmpty) {
          final b = stack.removeLast();
          durations.add((thread, b['name'] as String, (j['ts'] as num).toInt() - (b['ts'] as num).toInt()));
        }
    }
  }
  durations.sort((a, b) => b.$3.compareTo(a.$3));
  final seen = <String>{};
  for (final d in durations) {
    final key = '${d.$1}|${d.$2}';
    if (!seen.add(key)) continue;
    final all = durations.where((x) => x.$1 == d.$1 && x.$2 == d.$2).map((x) => x.$3).toList();
    final total = all.fold<int>(0, (s, v) => s + v);
    print('${(d.$3 / 1000).toStringAsFixed(1).padLeft(7)}ms max  '
        '${(total / 1000).toStringAsFixed(0).padLeft(6)}ms total  x${all.length.toString().padRight(4)} '
        '[${d.$1}] ${d.$2}');
    if (seen.length >= 30) break;
  }
}
