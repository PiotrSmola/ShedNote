// Values entered in the switchboard and circuit forms, normalised before saving.

import 'dart:ui';

import '../../../core/photos/photo_change.dart';

class BoardDraft {
  BoardDraft({required String name, this.photo = const KeepPhoto()}) : name = name.trim();

  final String name;
  final PhotoChange photo;

  bool get isValid => name.isNotEmpty;
}

class CircuitDraft {
  CircuitDraft({
    required this.number,
    required String name,
    String area = '',
    String feeds = '',
    this.position,
  }) : name = name.trim(),
       area = area.trim(),
       feeds = feeds.trim();

  final int number;
  final String name;
  final String area;
  final String feeds;
  final Offset? position;

  bool get isValid {
    final point = position;
    final inside = point == null || (point.dx >= 0 && point.dx <= 1 && point.dy >= 0 && point.dy <= 1);
    return number > 0 && name.isNotEmpty && inside;
  }
}
