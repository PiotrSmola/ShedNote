// Loans tab: "Lent out" and "Borrowed" segments, active loans first and returned ones in history. Wide
// windows show the selected loan's details beside the list.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/pane_split.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_detail_layout.dart';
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
  int? _selectedId;

  void _add() => Navigator.of(context).push(LoanFormScreen.route(direction: _direction));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loans = ref.watch(loansByDirectionProvider(_direction));
    final addLabel = _direction == LoanDirection.lentOut ? l10n.actionLend : l10n.actionAddBorrowed;

    return LayoutBuilder(
      builder: (context, constraints) => _build(
        context,
        loans,
        addLabel,
        PaneSplit.fits(constraints.maxWidth, features: MediaQuery.displayFeaturesOf(context)),
      ),
    );
  }

  Widget _build(BuildContext context, AsyncValue<List<Loan>> loans, String addLabel, bool split) {
    final l10n = context.l10n;
    void open(int id) {
      if (split) {
        setState(() => _selectedId = id);
      } else {
        Navigator.of(context).push(LoanDetailScreen.route(id));
      }
    }

    final listPane = Column(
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
              onSelectionChanged: (selection) => setState(() {
                _direction = selection.first;
                _selectedId = null;
              }),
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
                : _LoanList(loans: list, selectedId: split ? _selectedId : null, onOpen: open),
          ),
        ),
      ],
    );
    final selected = _selectedId;

    return Scaffold(
      floatingActionButtonLocation: split ? FloatingActionButtonLocation.startFloat : null,
      floatingActionButton: (loans.value?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              heroTag: 'loans-add',
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: Text(addLabel),
            )
          : null,
      body: split
          ? ListDetailLayout(
              list: listPane,
              detail: selected == null
                  ? EmptyState(icon: Icons.swap_horiz, message: l10n.loansSelectHint)
                  : LoanDetailScreen(
                      key: ValueKey(selected),
                      loanId: selected,
                      onClosed: () => setState(() => _selectedId = null),
                    ),
            )
          : listPane,
    );
  }
}

class _LoanList extends StatelessWidget {
  const _LoanList({required this.loans, required this.selectedId, required this.onOpen});

  final List<Loan> loans;
  final int? selectedId;
  final ValueChanged<int> onOpen;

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
        LoanTile(loan: loan, selected: loan.id == selectedId, onTap: () => onOpen(loan.id));

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
      children: [
        if (active.isNotEmpty) ...[header(l10n.loansActive), for (final loan in active) tile(loan)],
        if (history.isNotEmpty) ...[header(l10n.loansHistory), for (final loan in history) tile(loan)],
      ],
    );
  }
}
