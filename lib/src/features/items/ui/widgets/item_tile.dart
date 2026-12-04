// One row of the items list: thumbnail, name and where the item is right now.

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/stored_photo.dart';
import '../../domain/item_overview.dart';
import '../../domain/item_symbol.dart';
import 'item_symbols.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({super.key, required this.overview, required this.onTap, this.selected = false});

  final ItemOverview overview;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loan = overview.activeLoan;
    return ListTile(
      onTap: onTap,
      selected: selected,
      leading: StoredPhoto(
        relativePath: overview.item.photoPath,
        placeholderIcon: iconForSymbol(ItemSymbol.fromKey(overview.item.icon)),
        size: AppSpacing.thumbnail,
      ),
      title: Text(overview.item.name),
      subtitle: loan == null
          ? Text(overview.item.homePlace)
          : Text(l10n.itemWithPerson(loan.person), style: AppTextStyles.of(context).highlightedSubtitle),
    );
  }
}
