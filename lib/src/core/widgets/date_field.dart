// Read-only form row that shows a date and opens the date picker; optional dates can be cleared.

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../time/dates.dart';

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.emptyText,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final String? emptyText;

  Future<void> _pick(BuildContext context) async {
    final initial = value ?? firstDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(lastDate) ? lastDate : initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = value;
    return InkWell(
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: current != null && emptyText != null
              ? IconButton(
                  tooltip: l10n.actionClear,
                  icon: const Icon(Icons.close),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(current == null ? (emptyText ?? '') : formatDay(current, l10n.localeName)),
      ),
    );
  }
}
