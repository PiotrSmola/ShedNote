// One row of a loans list: item, the other person, dates and an overdue or returned label.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/time/dates.dart';
import '../../domain/loan_status.dart';

class LoanTile extends ConsumerWidget {
  const LoanTile({
    super.key,
    required this.loan,
    required this.onTap,
    this.showItemName = true,
    this.selected = false,
  });

  final Loan loan;
  final VoidCallback onTap;
  final bool showItemName;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final styles = AppTextStyles.of(context);
    final today = ref.watch(clockProvider)();
    final locale = l10n.localeName;
    final who = loan.direction == LoanDirection.lentOut
        ? l10n.loanTo(loan.person)
        : l10n.loanFrom(loan.person);
    final returnedAt = loan.returnedAt;

    final String status;
    final TextStyle? statusStyle;
    if (returnedAt != null) {
      status = l10n.loanReturnedOn(formatDay(returnedAt, locale));
      statusStyle = styles.positiveLabel;
    } else if (loan.isOverdueOn(today)) {
      status = l10n.loanOverdue;
      statusStyle = styles.highlightedSubtitle;
    } else if (loan.dueAt != null) {
      status = l10n.loanDue(formatDay(loan.dueAt!, locale));
      statusStyle = null;
    } else {
      status = l10n.loanSince(formatDay(loan.lentAt, locale));
      statusStyle = null;
    }

    return ListTile(
      onTap: onTap,
      selected: selected,
      leading: Icon(loan.direction == LoanDirection.lentOut ? Icons.call_made : Icons.call_received),
      title: Text(showItemName ? loan.itemName : who),
      subtitle: Text.rich(
        TextSpan(
          children: [
            if (showItemName) TextSpan(text: '$who${l10n.listSeparator}'),
            TextSpan(text: status, style: statusStyle),
          ],
        ),
      ),
    );
  }
}
