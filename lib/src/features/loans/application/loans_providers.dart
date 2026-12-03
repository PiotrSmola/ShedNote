// Riverpod providers exposing the loans repository and the streams the loan screens listen to.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/sharing/text_sharer.dart';
import '../data/loans_repository.dart';

final loansRepositoryProvider = Provider<LoansRepository>(
  (ref) => LoansRepository(ref.watch(databaseProvider)),
);

final textSharerProvider = Provider<TextSharer>((ref) => SystemTextSharer());

final loansByDirectionProvider = StreamProvider.family<List<Loan>, LoanDirection>(
  (ref, direction) => ref.watch(loansRepositoryProvider).watchByDirection(direction),
);

final loanProvider = StreamProvider.autoDispose.family<Loan?, int>(
  (ref, id) => ref.watch(loansRepositoryProvider).watchById(id),
);

final itemLoansProvider = StreamProvider.autoDispose.family<List<Loan>, int>(
  (ref, itemId) => ref.watch(loansRepositoryProvider).watchForItem(itemId),
);

final peopleProvider = StreamProvider.autoDispose<List<String>>(
  (ref) => ref.watch(loansRepositoryProvider).watchPeople(),
);

final lendableItemsProvider = StreamProvider.autoDispose<List<Item>>(
  (ref) => ref.watch(loansRepositoryProvider).watchLendableItems(),
);
