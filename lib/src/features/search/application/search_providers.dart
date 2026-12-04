// Riverpod providers for search results per group, keyed by the folded query.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../items/domain/item_overview.dart';
import '../data/search_repository.dart';
import '../domain/circuit_hit.dart';

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(databaseProvider)),
);

final itemSearchProvider = StreamProvider.autoDispose.family<List<ItemOverview>, String>(
  (ref, query) => ref.watch(searchRepositoryProvider).watchItems(query),
);

final loanSearchProvider = StreamProvider.autoDispose.family<List<Loan>, String>(
  (ref, query) => ref.watch(searchRepositoryProvider).watchLoans(query),
);

final upkeepSearchProvider = StreamProvider.autoDispose.family<List<UpkeepTask>, String>(
  (ref, query) => ref.watch(searchRepositoryProvider).watchUpkeep(query),
);

final circuitSearchProvider = StreamProvider.autoDispose.family<List<CircuitHit>, String>(
  (ref, query) => ref.watch(searchRepositoryProvider).watchCircuits(query),
);

final boardSearchProvider = StreamProvider.autoDispose.family<List<Board>, String>(
  (ref, query) => ref.watch(searchRepositoryProvider).watchBoards(query),
);
