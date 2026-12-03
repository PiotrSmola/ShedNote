// An item together with its active loan, which decides where the item currently is.

import '../../../core/database/app_database.dart';

class ItemOverview {
  const ItemOverview({required this.item, this.activeLoan});

  final Item item;
  final Loan? activeLoan;

  bool get isLent => activeLoan != null;
}
