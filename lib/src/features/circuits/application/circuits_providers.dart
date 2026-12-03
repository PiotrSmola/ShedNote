// Riverpod providers exposing the switchboard repository, editor and streams for the circuit screens.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/photos/image_size_reader.dart';
import '../../../core/providers.dart';
import '../data/boards_repository.dart';
import '../domain/board_overview.dart';
import 'board_editor.dart';

final imageSizeReaderProvider = Provider<ImageSizeReader>((ref) => DecodingImageSizeReader());

final boardsRepositoryProvider = Provider<BoardsRepository>(
  (ref) => BoardsRepository(ref.watch(databaseProvider), clock: ref.watch(clockProvider)),
);

final boardEditorProvider = Provider<BoardEditor>(
  (ref) => BoardEditor(
    ref.watch(boardsRepositoryProvider),
    ref.watch(photoStorageProvider),
    ref.watch(imageSizeReaderProvider),
  ),
);

final boardsProvider = StreamProvider<List<BoardOverview>>(
  (ref) => ref.watch(boardsRepositoryProvider).watchAll(),
);

final boardProvider = StreamProvider.autoDispose.family<Board?, int>(
  (ref, id) => ref.watch(boardsRepositoryProvider).watchBoard(id),
);

final circuitsProvider = StreamProvider.autoDispose.family<List<Circuit>, int>(
  (ref, boardId) => ref.watch(boardsRepositoryProvider).watchCircuits(boardId),
);

final circuitAreasProvider = StreamProvider.autoDispose<List<String>>(
  (ref) => ref.watch(boardsRepositoryProvider).watchAreas(),
);
