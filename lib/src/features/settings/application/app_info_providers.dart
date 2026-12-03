// Provides the installed app version for the settings screen.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

final appVersionProvider = FutureProvider<String>((ref) async => (await PackageInfo.fromPlatform()).version);
