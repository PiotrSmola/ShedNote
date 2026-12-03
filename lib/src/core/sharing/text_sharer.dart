// Abstraction over the system share sheet so features can share text and tests can capture it.

import 'package:share_plus/share_plus.dart';

abstract interface class TextSharer {
  Future<void> share(String text);
}

class SystemTextSharer implements TextSharer {
  @override
  Future<void> share(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}
