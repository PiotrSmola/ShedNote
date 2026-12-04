// Riverpod providers for the Start tab. The pro tips are drawn once per app start.

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/time/today.dart';
import '../../items/domain/item_overview.dart';
import '../data/home_repository.dart';
import '../domain/home_summary.dart';

const int attentionHorizonDays = 7;
const int recentItemsShown = 5;

final homeRepositoryProvider = Provider<HomeRepository>((ref) => HomeRepository(ref.watch(databaseProvider)));

final randomProvider = Provider<Random>((ref) => Random());

final proTipsProvider = Provider<List<int>>((ref) => pickProTips(ref.watch(randomProvider)));

final homeCountsProvider = StreamProvider<HomeCounts>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(homeRepositoryProvider)
      .watchCounts(DateTime(today.year, today.month, today.day + upkeepSoonHorizonDays));
});

final attentionUpkeepProvider = StreamProvider<List<UpkeepTask>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(homeRepositoryProvider)
      .watchUpkeepDueBy(DateTime(today.year, today.month, today.day + attentionHorizonDays));
});

final attentionLoansProvider = StreamProvider<List<Loan>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(homeRepositoryProvider)
      .watchLoansDueBy(DateTime(today.year, today.month, today.day + attentionHorizonDays));
});

final recentItemsProvider = StreamProvider<List<ItemOverview>>(
  (ref) => ref.watch(homeRepositoryProvider).watchRecentItems(recentItemsShown),
);
