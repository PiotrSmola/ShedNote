// One row of the items list: thumbnail, name and where the item is right now.

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/stored_photo.dart';
import '../../domain/item_overview.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({super.key, required this.overview, required this.onTap});

  final ItemOverview overview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final loan = overview.activeLoan;
    return ListTile(
      onTap: onTap,
      leading: StoredPhoto(
        relativePath: overview.item.photoPath,
        placeholderIcon: Icons.handyman_outlined,
        size: AppSpacing.thumbnail,
      ),
      title: Text(overview.item.name),
      subtitle: loan == null
          ? Text(overview.item.homePlace)
          : Text(
              l10n.itemWithPerson(loan.person),
              style: theme.listTileTheme.subtitleTextStyle?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}
