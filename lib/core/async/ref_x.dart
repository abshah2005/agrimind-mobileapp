import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

extension RefX on Ref {
  /// Re-runs the provider [interval] after it last built, while something listens to it.
  /// For live farm data (sensor readings, pump state). Keeps the previous value on screen
  /// while it refetches, so the UI does not flash a skeleton every cycle.
  void refreshEvery(Duration interval) {
    final timer = Timer(interval, invalidateSelf);
    onDispose(timer.cancel);
  }
}
