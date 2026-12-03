// Startup maintenance: removes photo files that no record references, e.g. left behind by a crash between
// copying a photo and saving its record. Recent files are kept so an in-progress save is never affected.

import '../database/app_database.dart';
import 'photo_storage.dart';

class PhotoCleanup {
  PhotoCleanup(this._database, this._photos, {required this._clock});

  static const Duration minAge = Duration(hours: 1);

  final AppDatabase _database;
  final PhotoStorage _photos;
  final DateTime Function() _clock;

  Future<int> run() async {
    final referenced = await _database.referencedPhotoPaths();
    return _photos.deleteUnreferenced(referenced, minAge: minAge, now: _clock());
  }
}
