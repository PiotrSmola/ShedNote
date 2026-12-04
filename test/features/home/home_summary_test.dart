// Unit tests for the Start tab models: drawing five distinct pro tips and counting days to a due date.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/time/dates.dart';
import 'package:shednote/src/features/home/domain/home_summary.dart';

void main() {
  test('draws five distinct tips out of fifty', () {
    for (var seed = 0; seed < 20; seed++) {
      final tips = pickProTips(Random(seed));
      expect(tips, hasLength(5));
      expect(tips.toSet(), hasLength(5));
      expect(tips.every((t) => t >= 1 && t <= 50), isTrue);
    }
  });

  test('different app starts usually show different tips', () {
    expect(pickProTips(Random(1)), isNot(pickProTips(Random(2))));
  });

  test('counts calendar days, ignoring the time of day', () {
    expect(daysUntil(DateTime(2026, 5, 11, 1), DateTime(2026, 5, 10, 23)), 1);
    expect(daysUntil(DateTime(2026, 5, 3), DateTime(2026, 5, 10)), -7);
    expect(daysUntil(DateTime(2026, 3, 30), DateTime(2026, 3, 28)), 2);
  });
}
