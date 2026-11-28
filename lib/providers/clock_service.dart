import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

/// Single source of truth for the displayed clock time.
///
/// One boundary-aligned timer replaces the per-widget periodic timers: it
/// fires exactly on each minute (or second) boundary, only at the finest
/// granularity a visible [ClockSubscriber] requested, and not at all while
/// nothing subscribes. The native side reports system clock changes (NTP
/// sync, manual time set, timezone) through
/// [FLauncherChannel.setClockChangedHandler], which calls [refresh] so the
/// displayed time corrects within a frame instead of up to a minute later.
class ClockService extends ChangeNotifier {
  DateTime _now = clock.now();
  DateTime get now => _now;

  /// Requested granularities (seconds) -> subscriber count.
  final Map<int, int> _subscriptions = {};
  Timer? _timer;

  void subscribe(Duration interval) {
    _changeSubscriptions(interval, 1);
  }

  void unsubscribe(Duration interval) {
    _changeSubscriptions(interval, -1);
  }

  void _changeSubscriptions(Duration interval, int delta) {
    final granularity = max(1, interval.inSeconds);
    final count = (_subscriptions[granularity] ?? 0) + delta;
    if (count > 0) {
      _subscriptions[granularity] = count;
    } else {
      _subscriptions.remove(granularity);
    }
    _reschedule();
  }

  /// Re-reads the clock immediately and re-aligns the next tick.
  ///
  /// Uses package:clock so tests can drive the time.
  void refresh() {
    _now = clock.now();
    notifyListeners();
    _reschedule();
  }

  int? get _tickSeconds {
    if (_subscriptions.isEmpty) return null;
    return _subscriptions.keys.reduce(min);
  }

  void _reschedule() {
    _timer?.cancel();
    _timer = null;

    final seconds = _tickSeconds;
    if (seconds == null) return;

    final tickMs = seconds * 1000;
    final nowMs = clock.now().millisecondsSinceEpoch;
    final nextTickMs = (nowMs ~/ tickMs + 1) * tickMs;
    _timer = Timer(Duration(milliseconds: nextTickMs - nowMs), _tick);
  }

  void _tick() {
    _now = clock.now();
    notifyListeners();
    _reschedule();
  }

  @visibleForTesting
  bool get hasActiveTimer => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
