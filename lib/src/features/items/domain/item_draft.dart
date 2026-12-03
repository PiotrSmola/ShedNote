// Values entered in the item form, normalised before they are saved.

import '../../../core/photos/photo_change.dart';

class ItemDraft {
  ItemDraft({
    required String name,
    required String homePlace,
    String note = '',
    this.photo = const KeepPhoto(),
  }) : name = name.trim(),
       homePlace = homePlace.trim(),
       note = note.trim();

  final String name;
  final String homePlace;
  final String note;
  final PhotoChange photo;

  bool get isValid => name.isNotEmpty && homePlace.isNotEmpty;
}
