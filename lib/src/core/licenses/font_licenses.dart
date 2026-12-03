// Registers the OFL licences of the bundled fonts so they appear on the licences page.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    const fonts = {
      'Barlow Semi Condensed': 'assets/fonts/OFL-BarlowSemiCondensed.txt',
      'Source Sans 3': 'assets/fonts/OFL-SourceSans3.txt',
    };
    for (final entry in fonts.entries) {
      final text = await rootBundle.loadString(entry.value);
      yield LicenseEntryWithLineBreaks([entry.key], text);
    }
  });
}
