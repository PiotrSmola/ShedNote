// Locations of everything ShedNote keeps on disk: the database file and the photos directory,
// all under one root so backup can treat them as a unit.

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AppStorage {
  AppStorage(this.rootDirectory);

  static const String databaseFileName = 'shednote.sqlite';
  static const String photosDirectoryName = 'photos';

  final Directory rootDirectory;

  static Future<AppStorage> open() async {
    final documents = await getApplicationDocumentsDirectory();
    final storage = AppStorage(documents);
    await storage.photosDirectory.create(recursive: true);
    return storage;
  }

  String get databasePath => p.join(rootDirectory.path, databaseFileName);

  Directory get photosDirectory => Directory(p.join(rootDirectory.path, photosDirectoryName));

  File resolve(String relativePath) => File(p.join(rootDirectory.path, relativePath));
}
