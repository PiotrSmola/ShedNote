// Plain models shown on the Start tab: entry counts, picking the daily pro tips and days until a due date.

import 'dart:math';

class HomeCounts {
  const HomeCounts({
    required this.items,
    required this.lentOut,
    required this.borrowed,
    required this.boards,
  });

  final int items;
  final int lentOut;
  final int borrowed;
  final int boards;

  bool get isEmpty => items == 0 && lentOut == 0 && borrowed == 0 && boards == 0;
}

const int proTipCount = 50;
const int proTipsShown = 5;

List<int> pickProTips(Random random, {int total = proTipCount, int count = proTipsShown}) {
  final indexes = List<int>.generate(total, (i) => i + 1)..shuffle(random);
  return indexes.take(count).toList();
}

int daysUntil(DateTime due, DateTime today) => DateTime.utc(
  due.year,
  due.month,
  due.day,
).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
