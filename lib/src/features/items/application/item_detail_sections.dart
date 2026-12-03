// Extension point for the item details screen: other features (e.g. loans) contribute sections here,
// wired up in the app layer, so the items feature does not depend on them.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/item_overview.dart';

typedef ItemDetailSectionBuilder = Widget Function(BuildContext context, ItemOverview overview);

final itemDetailSectionsProvider = Provider<List<ItemDetailSectionBuilder>>((ref) => const []);
