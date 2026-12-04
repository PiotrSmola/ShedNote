// Riverpod providers exposing the items repository, editor, the streams the item screens listen to and the
// place chosen in the items list filter.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/items_repository.dart';
import '../domain/item_overview.dart';
import 'item_editor.dart';

final itemsRepositoryProvider = Provider<ItemsRepository>(
  (ref) => ItemsRepository(ref.watch(databaseProvider), clock: ref.watch(clockProvider)),
);

final itemEditorProvider = Provider<ItemEditor>(
  (ref) => ItemEditor(ref.watch(itemsRepositoryProvider), ref.watch(photoStorageProvider)),
);

final itemsProvider = StreamProvider<List<ItemOverview>>(
  (ref) => ref.watch(itemsRepositoryProvider).watchAll(),
);

final itemProvider = StreamProvider.autoDispose.family<ItemOverview?, int>(
  (ref, id) => ref.watch(itemsRepositoryProvider).watchById(id),
);

final placesProvider = StreamProvider.autoDispose<List<String>>(
  (ref) => ref.watch(itemsRepositoryProvider).watchPlaces(),
);

class PlaceFilterController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? place) => state = place;
}

final itemPlaceFilterProvider = NotifierProvider<PlaceFilterController, String?>(PlaceFilterController.new);
