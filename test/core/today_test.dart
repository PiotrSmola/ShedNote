// Unit tests for today's date state: it starts at the clock's day and moves only when the day changes.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/providers.dart';
import 'package:shednote/src/core/time/today.dart';

void main() {
  test('refresh moves today to the clock day', () {
    var now = DateTime(2026, 12, 3, 23, 59);
    final container = ProviderContainer(overrides: [clockProvider.overrideWithValue(() => now)]);
    addTearDown(container.dispose);

    expect(container.read(todayProvider), DateTime(2026, 12, 3));
    now = DateTime(2026, 12, 4, 0, 5);
    container.read(todayProvider.notifier).refresh();
    expect(container.read(todayProvider), DateTime(2026, 12, 4));
  });
}
