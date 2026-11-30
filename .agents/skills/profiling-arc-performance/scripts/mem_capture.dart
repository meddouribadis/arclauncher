import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

/// Usage: dart mem_capture.dart <ws-uri>
/// Prints Dart heap usage, heap capacity and external memory for each isolate.
Future<void> main(List<String> args) async {
  final service = await vmServiceConnectUri(args[0]);
  final vm = await service.getVM();
  for (final ref in vm.isolates!) {
    final usage = await service.getMemoryUsage(ref.id!);
    String mb(int? b) => '${((b ?? 0) / 1048576).toStringAsFixed(1)}MB';
    print('${ref.name}: heapUsage=${mb(usage.heapUsage)} heapCapacity=${mb(usage.heapCapacity)} external=${mb(usage.externalUsage)}');
  }
  await service.dispose();
}
