// A switchboard with the number of circuits described on it, for the boards list.

import '../../../core/database/app_database.dart';

class BoardOverview {
  const BoardOverview({required this.board, required this.circuitCount});

  final Board board;
  final int circuitCount;
}
