// Form for recording a loan: lending an own item (picked from the list or created on the spot)
// or something borrowed from someone else. With an existing loan it edits the person, dates and note,
// and the item name of borrowed things.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/field_limits.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/time/dates.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../core/widgets/suggestion_field.dart';
import '../../items/ui/item_form_screen.dart';
import '../application/loans_providers.dart';
import '../domain/loan_draft.dart';
import '../domain/loan_errors.dart';

class LoanFormScreen extends ConsumerStatefulWidget {
  const LoanFormScreen({super.key, required this.direction, this.itemId, this.loan});

  final LoanDirection direction;
  final int? itemId;
  final Loan? loan;

  static Route<int> route({required LoanDirection direction, int? itemId}) => MaterialPageRoute(
    builder: (_) => LoanFormScreen(direction: direction, itemId: itemId),
    fullscreenDialog: true,
  );

  static Route<int> editRoute(Loan loan) => MaterialPageRoute(
    builder: (_) => LoanFormScreen(direction: loan.direction, loan: loan),
    fullscreenDialog: true,
  );

  @override
  ConsumerState<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends ConsumerState<LoanFormScreen> {
  static const int _yearsRange = 10;

  final _formKey = GlobalKey<FormState>();
  final _itemName = TextEditingController();
  final _person = TextEditingController();
  final _note = TextEditingController();
  int? _itemId;
  late final DateTime _today;
  late DateTime _lentAt;
  DateTime? _dueAt;
  bool _saving = false;

  bool get _lendingOwnItem => widget.direction == LoanDirection.lentOut;
  bool get _editing => widget.loan != null;

  @override
  void initState() {
    super.initState();
    _itemId = widget.itemId;
    _today = dateOnly(ref.read(clockProvider)());
    _lentAt = _today;
    final loan = widget.loan;
    if (loan != null) {
      _itemId = loan.itemId;
      _itemName.text = loan.itemName;
      _person.text = loan.person;
      _note.text = loan.note;
      _lentAt = dateOnly(loan.lentAt);
      _dueAt = loan.dueAt == null ? null : dateOnly(loan.dueAt!);
    }
  }

  DateTime get _lastLentDate {
    final returnedAt = widget.loan?.returnedAt;
    return returnedAt == null ? _today : dateOnly(returnedAt);
  }

  @override
  void dispose() {
    _itemName.dispose();
    _person.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _createItem() async {
    final id = await Navigator.of(context).push(ItemFormScreen.route());
    if (id != null && mounted) setState(() => _itemId = id);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.loan;
    if (existing != null) {
      await _update(existing);
      return;
    }
    final draft = _lendingOwnItem
        ? LoanDraft.lentOut(
            itemId: _itemId!,
            person: _person.text,
            lentAt: _lentAt,
            dueAt: _dueAt,
            note: _note.text,
          )
        : LoanDraft.borrowed(
            itemName: _itemName.text,
            owner: _person.text,
            lentAt: _lentAt,
            dueAt: _dueAt,
            note: _note.text,
          );
    setState(() => _saving = true);
    try {
      final id = await ref.read(loansRepositoryProvider).create(draft);
      if (mounted) navigator.pop(id);
    } on ItemAlreadyLentException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.loanAlreadyLent)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _update(Loan loan) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final edit = LoanEdit(
      person: _person.text,
      lentAt: _lentAt,
      dueAt: _dueAt,
      note: _note.text,
      itemName: _lendingOwnItem ? null : _itemName.text,
    );
    setState(() => _saving = true);
    try {
      await ref.read(loansRepositoryProvider).update(loan.id, edit);
      if (mounted) navigator.pop(loan.id);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final people = ref.watch(peopleProvider).value ?? const <String>[];
    final earliest = DateTime(_today.year - _yearsRange);
    final firstDate = _lentAt.isBefore(earliest) ? _lentAt : earliest;
    final latest = DateTime(_today.year + _yearsRange);
    final due = _dueAt;
    final lastDueDate = due != null && due.isAfter(latest) ? due : latest;
    String? required(String? value, String message) => (value ?? '').trim().isEmpty ? message : null;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _editing
                ? l10n.loanEdit
                : _lendingOwnItem
                ? l10n.loanNewLentOut
                : l10n.loanNewBorrowed,
          ),
          actions: [
            TextButton(onPressed: _saving ? null : _save, child: Text(l10n.actionSave)),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
        body: ReadableWidth(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (_lendingOwnItem && _editing)
                  InputDecorator(
                    decoration: InputDecoration(labelText: l10n.loanItemLabel),
                    child: Text(widget.loan!.itemName, style: Theme.of(context).textTheme.bodyLarge),
                  )
                else if (_lendingOwnItem)
                  _ItemPicker(
                    selectedId: _itemId,
                    onChanged: (id) => setState(() => _itemId = id),
                    onCreate: _createItem,
                  )
                else
                  TextFormField(
                    controller: _itemName,
                    autofocus: !_editing,
                    maxLength: FieldLimits.shortText,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.loanBorrowedItemLabel,
                      hintText: l10n.loanBorrowedItemHint,
                      counterText: '',
                    ),
                    validator: (value) => required(value, l10n.itemNameRequired),
                  ),
                const SizedBox(height: AppSpacing.md),
                SuggestionField(
                  controller: _person,
                  suggestions: people,
                  label: _lendingOwnItem ? l10n.loanPersonLabel : l10n.loanOwnerLabel,
                  validator: (value) => required(value, l10n.loanPersonRequired),
                ),
                const SizedBox(height: AppSpacing.md),
                DateField(
                  label: l10n.loanLentAtLabel,
                  value: _lentAt,
                  firstDate: firstDate,
                  lastDate: _lastLentDate,
                  onChanged: (value) => setState(() {
                    _lentAt = value ?? _lentAt;
                    final due = _dueAt;
                    if (due != null && due.isBefore(_lentAt)) _dueAt = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                DateField(
                  label: l10n.loanDueLabel,
                  value: _dueAt,
                  emptyText: l10n.loanNoDue,
                  firstDate: _lentAt,
                  lastDate: lastDueDate,
                  onChanged: (value) => setState(() => _dueAt = value),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _note,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: FieldLimits.longText,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.itemNoteLabel, counterText: ''),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.actionSave)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemPicker extends ConsumerWidget {
  const _ItemPicker({required this.selectedId, required this.onChanged, required this.onCreate});

  final int? selectedId;
  final ValueChanged<int?> onChanged;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = ref.watch(lendableItemsProvider).value ?? const <Item>[];
    final known = items.any((item) => item.id == selectedId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          initialValue: known ? selectedId : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.loanItemLabel),
          items: [
            for (final item in items)
              DropdownMenuItem(
                value: item.id,
                child: Text(item.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
          validator: (value) => value == null ? l10n.loanItemRequired : null,
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(l10n.loanNoLendableItems, style: Theme.of(context).textTheme.bodyMedium),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(onPressed: onCreate, icon: const Icon(Icons.add), label: Text(l10n.itemNew)),
        ),
      ],
    );
  }
}
