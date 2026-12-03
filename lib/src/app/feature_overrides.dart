// Wires features together through their extension points, e.g. the loans section on item details.

import 'package:flutter_riverpod/misc.dart' show Override;

import '../features/items/application/item_detail_sections.dart';
import '../features/loans/ui/widgets/item_loan_section.dart';

final List<Override> featureOverrides = [
  itemDetailSectionsProvider.overrideWithValue([(context, overview) => ItemLoanSection(overview: overview)]),
];
