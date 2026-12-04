// Loan details: what, who and when, with "Mark as returned", "Remind" (share sheet), a loan slip with a QR
// code shared as an image, edit and delete.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/paper/paper_job.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/dates.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/readable_width.dart';
import '../../items/ui/item_detail_screen.dart';
import '../application/loan_reminder.dart';
import '../application/loan_slip.dart';
import '../application/loans_providers.dart';
import '../domain/loan_status.dart';
import 'loan_form_screen.dart';

class LoanDetailScreen extends ConsumerWidget {
  const LoanDetailScreen({super.key, required this.loanId, this.onClosed});

  final int loanId;
  final VoidCallback? onClosed;

  static Route<void> route(int loanId) => MaterialPageRoute(builder: (_) => LoanDetailScreen(loanId: loanId));

  Future<void> _delete(BuildContext context, WidgetRef ref, Loan loan) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (!await confirmDelete(context, loan.itemName)) return;
    try {
      await ref.read(loansRepositoryProvider).delete(loan.id);
      if (!context.mounted) return;
      final closed = onClosed;
      if (closed != null) {
        closed();
      } else {
        navigator.pop();
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.deleteFailed)));
    }
  }

  Future<void> _remind(BuildContext context, WidgetRef ref, Loan loan) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(textSharerProvider)
          .share(buildReminderMessage(l10n, loan, today: dateOnly(ref.read(clockProvider)())));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
    }
  }

  Future<void> _shareSlip(BuildContext context, WidgetRef ref, Loan loan) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(paperJobProvider.notifier)
          .run(() => ref.read(loanSlipExporterProvider).share(loan, l10n));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.paperFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loan = ref.watch(loanProvider(loanId));
    return loan.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.loadFailed)),
      ),
      data: (loan) => loan == null
          ? Scaffold(
              appBar: AppBar(),
              body: Center(child: Text(l10n.loanNotFound)),
            )
          : _LoanDetails(
              loan: loan,
              onDelete: () => _delete(context, ref, loan),
              onEdit: () => Navigator.of(context).push(LoanFormScreen.editRoute(loan)),
              onRemind: () => _remind(context, ref, loan),
              onShareSlip: () => _shareSlip(context, ref, loan),
              onReturn: () =>
                  ref.read(loansRepositoryProvider).markReturned(loan.id, ref.read(clockProvider)()),
            ),
    );
  }
}

class _LoanDetails extends ConsumerWidget {
  const _LoanDetails({
    required this.loan,
    required this.onDelete,
    required this.onEdit,
    required this.onRemind,
    required this.onShareSlip,
    required this.onReturn,
  });

  final Loan loan;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onRemind;
  final VoidCallback onShareSlip;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final styles = AppTextStyles.of(context);
    final lentOut = loan.direction == LoanDirection.lentOut;
    final overdue = loan.isOverdueOn(ref.watch(clockProvider)());
    final itemId = loan.itemId;
    final returnedAt = loan.returnedAt;

    Widget field(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: styles.fieldLabel),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: style ?? Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(loan.itemName),
        actions: [
          IconButton(
            tooltip: l10n.actionShareSlip,
            icon: const Icon(Icons.qr_code_2),
            onPressed: onShareSlip,
          ),
          IconButton(tooltip: l10n.actionEdit, icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
          IconButton(tooltip: l10n.actionDelete, icon: const Icon(Icons.delete_outline), onPressed: onDelete),
        ],
      ),
      body: ReadableWidth(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            field(lentOut ? l10n.loanPersonLabel : l10n.loanOwnerLabel, loan.person),
            field(l10n.loanLentAtLabel, formatDay(loan.lentAt, locale)),
            if (loan.dueAt != null)
              field(
                l10n.loanDueLabel,
                overdue
                    ? '${formatDay(loan.dueAt!, locale)}${l10n.listSeparator}${l10n.loanOverdue}'
                    : formatDay(loan.dueAt!, locale),
                style: overdue ? styles.highlightedSubtitle : null,
              ),
            if (returnedAt != null)
              field(
                l10n.loanStatusLabel,
                l10n.loanReturnedOn(formatDay(returnedAt, locale)),
                style: styles.positiveLabel,
              ),
            if (loan.note.isNotEmpty) field(l10n.itemNote, loan.note),
            if (itemId != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(ItemDetailScreen.route(itemId)),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(l10n.loanOpenItem),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            if (loan.isActive) ...[
              FilledButton.icon(
                onPressed: onReturn,
                icon: const Icon(Icons.assignment_return_outlined),
                label: Text(lentOut ? l10n.actionMarkReturned : l10n.actionMarkGivenBack),
              ),
              if (lentOut) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: onRemind,
                  icon: const Icon(Icons.share_outlined),
                  label: Text(l10n.actionRemind),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
