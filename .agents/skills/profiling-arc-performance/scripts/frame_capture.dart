import 'dart:async';
import 'dart:io';

import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

/// Usage: dart frame_capture.dart <ws-uri> <seconds> <label>
Future<void> main(List<String> args) async {
  final uri = args[0];
  final seconds = int.parse(args[1]);
  final label = args.length > 2 ? args[2] : 'capture';
  final service = await vmServiceConnectUri(uri);
  await service.streamListen(EventStreams.kExtension);

  final builds = <int>[];
  final rasters = <int>[];
  final sub = service.onExtensionEvent.listen((e) {
    if (e.extensionKind != 'Flutter.Frame') return;
    final data = e.extensionData!.data;
    builds.add((data['build'] as num).toInt());
    rasters.add((data['raster'] as num).toInt());
  });

  await Future<void>.delayed(Duration(seconds: seconds));
  await sub.cancel();
  await service.dispose();

  String stats(List<int> v) {
    if (v.isEmpty) return 'n/a';
    final s = [...v]..sort();
    int p(double q) => s[((s.length - 1) * q).round()];
    return 'p50=${(p(.5) / 1000).toStringAsFixed(1)}ms '
        'p90=${(p(.9) / 1000).toStringAsFixed(1)}ms '
        'p99=${(p(.99) / 1000).toStringAsFixed(1)}ms '
        'max=${(s.last / 1000).toStringAsFixed(1)}ms';
  }

  const budget = 16667;
  final janky = [for (var i = 0; i < builds.length; i++) if (builds[i] > budget || rasters[i] > budget) i].length;
  stdout.writeln('[$label] ${seconds}s frames=${builds.length} '
      '(${(builds.length / seconds).toStringAsFixed(1)} fps) janky=$janky');
  stdout.writeln('  build  ${stats(builds)}');
  stdout.writeln('  raster ${stats(rasters)}');
}
