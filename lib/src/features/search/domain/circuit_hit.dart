// A circuit found by search, together with the switchboard it belongs to.

import '../../../core/database/app_database.dart';

class CircuitHit {
  const CircuitHit({required this.circuit, required this.board});

  final Circuit circuit;
  final Board board;
}
