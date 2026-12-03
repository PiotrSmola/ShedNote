// Shortcut for reading generated localizations from a BuildContext.

import 'package:flutter/widgets.dart';

import '../../../l10n/gen/app_localizations.dart';

export '../../../l10n/gen/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
