// Plain models shown on the Start tab: entry counts (with upkeep due within the next 30 days) and picking
// the pro tips shown on each app start.

import 'dart:math';

const int upkeepSoonHorizonDays = 30;

class HomeCounts {
  const HomeCounts({
    required this.items,
    required this.lentOut,
    required this.borrowed,
    required this.boards,
    required this.upkeep,
    required this.upkeepSoon,
  });

  final int items;
  final int lentOut;
  final int borrowed;
  final int boards;
  final int upkeep;
  final int upkeepSoon;

  bool get isEmpty => items == 0 && lentOut == 0 && borrowed == 0 && boards == 0 && upkeep == 0;
}

const int proTipCount = 50;
const int proTipsShown = 5;

List<int> pickProTips(Random random, {int total = proTipCount, int count = proTipsShown}) {
  final indexes = List<int>.generate(total, (i) => i + 1)..shuffle(random);
  return indexes.take(count).toList();
}
