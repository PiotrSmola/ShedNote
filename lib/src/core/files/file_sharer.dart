// Shares a file from disk through the system share sheet (used for backups, which can be too large to keep
// in memory) and tells whether the user actually sent it somewhere. Tests replace it with a fake.

import 'package:share_plus/share_plus.dart';

abstract interface class FileSharer {
  Future<bool> shareFile(String path, {required String name, required String mimeType});
}

class SystemFileSharer implements FileSharer {
  @override
  Future<bool> shareFile(String path, {required String name, required String mimeType}) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: mimeType, name: name)],
        fileNameOverrides: [name],
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }
}
