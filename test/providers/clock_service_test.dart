import 'package:arclauncher/providers/clock_service.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("no timer runs while nothing subscribes", () {
    FakeAsync(initialTime: DateTime(2026, 1, 1, 10, 32, 17)).run((async) {
      final clockService = ClockService();
      expect(clockService.hasActiveTimer, isFalse);
      async.elapse(const Duration(minutes: 10));
      expect(clockService.hasActiveTimer, isFalse);
    });
  });

  test("minute ticks are aligned to the wall-clock minute boundary", () {
    FakeAsync(initialTime: DateTime(2026, 1, 1, 10, 32, 17)).run((async) {
      final clockService = ClockService();
      var ticks = 0;
      clockService.addListener(() => ticks++);

      clockService.subscribe(const Duration(minutes: 1));
      expect(clockService.hasActiveTimer, isTrue);

      // 43 seconds to the next boundary: nothing fires before it.
      async.elapse(const Duration(seconds: 42));
      expect(ticks, 0);

      async.elapse(const Duration(seconds: 2));
      expect(ticks, 1);
      expect(clockService.now, DateTime(2026, 1, 1, 10, 33, 0));

      // And the next tick lands exactly on the following boundary.
      async.elapse(const Duration(minutes: 1));
      expect(ticks, 2);
      expect(clockService.now, DateTime(2026, 1, 1, 10, 34, 0));
    });
  });

  test("subscribing with seconds granularity ticks every second", () {
    FakeAsync(initialTime: DateTime(2026, 1, 1, 10, 32, 17, 400)).run((async) {
      final clockService = ClockService();

      clockService.subscribe(const Duration(seconds: 1));
      async.elapse(const Duration(seconds: 3));
      // Ticks are aligned to whole seconds, regardless of subscribe time.
      expect(clockService.now, DateTime(2026, 1, 1, 10, 32, 20));
    });
  });

  test("refresh corrects the time immediately after a system clock jump", () {
    // Simulates the NTP sync from the issue: the system clock moves forward
    // while the launcher is already showing a stale time.
    var systemNow = DateTime(2026, 1, 1, 10, 32, 17);
    withClock(Clock(() => systemNow), () {
      final clockService = ClockService();
      var notifications = 0;
      clockService.addListener(() => notifications++);
      clockService.subscribe(const Duration(minutes: 1));
      expect(clockService.now, DateTime(2026, 1, 1, 10, 32, 17));

      systemNow = DateTime(2026, 1, 1, 11, 59, 30);
      clockService.refresh();
      expect(notifications, 1);
      expect(clockService.now, DateTime(2026, 1, 1, 11, 59, 30));
      clockService.dispose();
    });
  });

  test("unsubscribing the last consumer stops the timer", () {
    FakeAsync(initialTime: DateTime(2026, 1, 1, 10, 32, 17)).run((async) {
      final clockService = ClockService();
      clockService.subscribe(const Duration(minutes: 1));
      clockService.subscribe(const Duration(seconds: 1));
      expect(clockService.hasActiveTimer, isTrue);

      clockService.unsubscribe(const Duration(seconds: 1));
      expect(clockService.hasActiveTimer, isTrue);

      clockService.unsubscribe(const Duration(minutes: 1));
      expect(clockService.hasActiveTimer, isFalse);
      clockService.dispose();
    });
  });
}
