// Labelled status badge for an item: in place, or lent out to a named person.

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/item_overview.dart';

class ItemStatusChip extends StatelessWidget {
  const ItemStatusChip({super.key, required this.overview});

  final ItemOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final loan = overview.activeLoan;
    final lent = loan != null;
    final label = lent ? '${l10n.itemStatusLent} · ${l10n.itemWithPerson(loan.person)}' : l10n.itemStatusHome;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + AppSpacing.xs,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: lent ? scheme.primaryContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            lent ? Icons.call_made : Icons.check_circle_outline,
            size: AppSpacing.md + 2,
            color: lent ? scheme.primary : scheme.secondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(label, style: Theme.of(context).textTheme.labelLarge)),
        ],
      ),
    );
  }
}
