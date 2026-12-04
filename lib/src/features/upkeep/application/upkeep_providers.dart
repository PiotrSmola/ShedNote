// Riverpod providers exposing the upkeep repository and the streams the upkeep screens listen to.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../data/upkeep_repository.dart';

final upkeepRepositoryProvider = Provider<UpkeepRepository>(
  (ref) => UpkeepRepository(ref.watch(databaseProvider), clock: ref.watch(clockProvider)),
);

final upkeepTasksProvider = StreamProvider<List<UpkeepTask>>(
  (ref) => ref.watch(upkeepRepositoryProvider).watchAll(),
);

final upkeepTaskProvider = StreamProvider.autoDispose.family<UpkeepTask?, int>(
  (ref, id) => ref.watch(upkeepRepositoryProvider).watchById(id),
);

final upkeepLogProvider = StreamProvider.autoDispose.family<List<UpkeepLogEntry>, int>(
  (ref, id) => ref.watch(upkeepRepositoryProvider).watchLog(id),
);

final upkeepSubjectsProvider = StreamProvider.autoDispose<List<String>>(
  (ref) => ref.watch(upkeepRepositoryProvider).watchSubjects(),
);
