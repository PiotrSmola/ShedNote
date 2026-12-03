// Loans section shown on the item details screen: the primary Lend / Mark as returned action
// and the item's loan history.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../items/domain/item_overview.dart';
import '../../application/loans_providers.dart';
import '../loan_detail_screen.dart';
import '../loan_form_screen.dart';
import 'loan_tile.dart';

class ItemLoanSection extends ConsumerWidget {
  const ItemLoanSection({super.key, required this.overview});

  final ItemOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final itemId = overview.item.id;
    final history = ref.watch(itemLoansProvider(itemId)).value ?? const <Loan>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (overview.isLent)
          FilledButton.icon(
            onPressed: () =>
                ref.read(loansRepositoryProvider).markItemReturned(itemId, ref.read(clockProvider)()),
            icon: const Icon(Icons.assignment_return_outlined),
            label: Text(l10n.actionMarkReturned),
          )
        else
          FilledButton.icon(
            onPressed: () =>
                Navigator.of(context)
                    .push(LoanFormScreen.route(direction: LoanDirection.lentOut, itemId: itemId)),
            icon: const Icon(Icons.call_made),
            label: Text(l10n.actionLend),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.itemLoanHistory, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        if (history.isEmpty)
          Text(l10n.itemNoLoans, style: Theme.of(context).textTheme.bodyMedium)
        else
          for (final loan in history)
            LoanTile(
              loan: loan,
              showItemName: false,
              onTap: () => Navigator.of(context).push(LoanDetailScreen.route(loan.id)),
            ),
      ],
    );
  }
}
