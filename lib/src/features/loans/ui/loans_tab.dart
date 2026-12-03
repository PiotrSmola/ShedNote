// Loans tab: "Lent out" and "Borrowed" segments, active loans first and returned ones in history.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/loans_providers.dart';
import '../domain/loan_status.dart';
import 'loan_detail_screen.dart';
import 'loan_form_screen.dart';
import 'widgets/loan_tile.dart';

class LoansTab extends ConsumerStatefulWidget {
  const LoansTab({super.key});

  @override
  ConsumerState<LoansTab> createState() => _LoansTabState();
}

class _LoansTabState extends ConsumerState<LoansTab> {
  LoanDirection _direction = LoanDirection.lentOut;

  void _add() => Navigator.of(context).push(LoanFormScreen.route(direction: _direction));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loans = ref.watch(loansByDirectionProvider(_direction));
    final addLabel = _direction == LoanDirection.lentOut ? l10n.actionLend : l10n.actionAddBorrowed;

    return Scaffold(
      floatingActionButton: (loans.value?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              heroTag: 'loans-add',
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: Text(addLabel),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<LoanDirection>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: LoanDirection.lentOut, label: Text(l10n.loansLentOut)),
                  ButtonSegment(value: LoanDirection.borrowed, label: Text(l10n.loansBorrowed)),
                ],
                selected: {_direction},
                onSelectionChanged: (selection) => setState(() => _direction = selection.first),
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: loans.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text(l10n.loadFailed)),
              data: (list) => list.isEmpty
                  ? EmptyState(
                      icon: Icons.swap_horiz,
                      message: _direction == LoanDirection.lentOut
                          ? l10n.loansEmptyLentOut
                          : l10n.loansEmptyBorrowed,
                      actionLabel: addLabel,
                      onAction: _add,
                    )
                  : _LoanList(loans: list),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoanList extends StatelessWidget {
  const _LoanList({required this.loans});

  final List<Loan> loans;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final active = loans.where((loan) => loan.isActive).toList();
    final history = loans.where((loan) => !loan.isActive).toList();

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );

    Widget tile(Loan loan) =>
        LoanTile(loan: loan, onTap: () => Navigator.of(context).push(LoanDetailScreen.route(loan.id)));

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
      children: [
        if (active.isNotEmpty) ...[header(l10n.loansActive), for (final loan in active) tile(loan)],
        if (history.isNotEmpty) ...[header(l10n.loansHistory), for (final loan in history) tile(loan)],
      ],
    );
  }
}
