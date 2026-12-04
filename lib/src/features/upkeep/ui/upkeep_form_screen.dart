// Form for adding or editing an upkeep schedule: name, kind, object or place, repeat interval, next date and
// note. A new schedule can start from a template and record when it was last done, which sets the next date.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/field_limits.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/time/today.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../core/widgets/suggestion_field.dart';
import '../application/upkeep_providers.dart';
import '../domain/upkeep_draft.dart';
import '../domain/upkeep_kind.dart';
import '../domain/upkeep_schedule.dart';
import 'widgets/upkeep_kinds.dart';

class UpkeepFormScreen extends ConsumerStatefulWidget {
  const UpkeepFormScreen({super.key, this.task, this.kind = UpkeepKind.other});

  final UpkeepTask? task;
  final UpkeepKind kind;

  static Route<int> route({UpkeepTask? task, UpkeepKind kind = UpkeepKind.other}) => MaterialPageRoute(
    builder: (_) => UpkeepFormScreen(task: task, kind: kind),
    fullscreenDialog: true,
  );

  @override
  ConsumerState<UpkeepFormScreen> createState() => _UpkeepFormScreenState();
}

class _UpkeepFormScreenState extends ConsumerState<UpkeepFormScreen> {
  static const int _yearsBack = 10;
  static const int _yearsAhead = 20;

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _subject = TextEditingController();
  final _note = TextEditingController();
  late UpkeepKind _kind;
  int? _interval;
  DateTime? _lastDone;
  DateTime? _nextDue;
  late final DateTime _today;
  bool _saving = false;

  bool get _editing => widget.task != null;

  @override
  void initState() {
    super.initState();
    _today = ref.read(todayProvider);
    final task = widget.task;
    if (task != null) {
      _kind = UpkeepKind.fromKey(task.kind);
      _name.text = task.name;
      _subject.text = task.subject;
      _note.text = task.note;
      _interval = task.intervalMonths;
      _nextDue = task.nextDueAt;
    } else {
      _kind = widget.kind;
      _interval = widget.kind.defaultInterval;
      _nextDue = _interval == null ? _today : addMonths(_today, _interval!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_editing && _name.text.isEmpty && widget.kind != UpkeepKind.other) {
      _name.text = kindLabel(context.l10n, widget.kind);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _subject.dispose();
    _note.dispose();
    super.dispose();
  }

  void _recomputeNextDue() {
    final last = _lastDone;
    final interval = _interval;
    if (last != null && interval != null) _nextDue = addMonths(last, interval);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final draft = UpkeepDraft(
      name: _name.text,
      kind: _kind,
      subject: _subject.text,
      intervalMonths: _interval,
      nextDueAt: _nextDue,
      lastDoneAt: _editing ? null : _lastDone,
      note: _note.text,
    );
    setState(() => _saving = true);
    try {
      final repository = ref.read(upkeepRepositoryProvider);
      final existing = widget.task;
      final int id;
      if (existing == null) {
        id = await repository.insert(draft);
      } else {
        await repository.update(existing.id, draft);
        id = existing.id;
      }
      if (mounted) navigator.pop(id);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final subjects = ref.watch(upkeepSubjectsProvider).value ?? const <String>[];
    final intervals = {...UpkeepDraft.intervalChoices, ?_interval}.toList()..sort();

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? l10n.upkeepEdit : l10n.upkeepNew),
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
                TextFormField(
                  controller: _name,
                  autofocus: !_editing && widget.kind == UpkeepKind.other,
                  maxLength: FieldLimits.shortText,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.upkeepNameLabel, counterText: ''),
                  validator: (value) => (value ?? '').trim().isEmpty ? l10n.upkeepNameRequired : null,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<UpkeepKind>(
                  initialValue: _kind,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.upkeepKindLabel),
                  items: [
                    for (final kind in UpkeepKind.values)
                      DropdownMenuItem(
                        value: kind,
                        child: Row(
                          children: [
                            Icon(iconForKind(kind)),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: Text(kindLabel(l10n, kind), overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (kind) => setState(() => _kind = kind ?? _kind),
                ),
                const SizedBox(height: AppSpacing.md),
                SuggestionField(
                  controller: _subject,
                  suggestions: subjects,
                  label: l10n.upkeepSubjectLabel,
                  hint: l10n.upkeepSubjectHint,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<int?>(
                  initialValue: _interval,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.upkeepIntervalLabel),
                  items: [
                    DropdownMenuItem<int?>(child: Text(l10n.upkeepIntervalNone)),
                    for (final months in intervals)
                      DropdownMenuItem<int?>(value: months, child: Text(l10n.upkeepIntervalMonths(months))),
                  ],
                  onChanged: (months) => setState(() {
                    _interval = months;
                    _recomputeNextDue();
                  }),
                ),
                if (!_editing) ...[
                  const SizedBox(height: AppSpacing.md),
                  DateField(
                    label: l10n.upkeepLastDoneLabel,
                    value: _lastDone,
                    emptyText: l10n.upkeepLastDoneNone,
                    firstDate: DateTime(_today.year - _yearsBack),
                    lastDate: _today,
                    onChanged: (value) => setState(() {
                      _lastDone = value;
                      _recomputeNextDue();
                    }),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                DateField(
                  label: l10n.upkeepNextDueLabel,
                  value: _nextDue,
                  emptyText: l10n.upkeepStatusDone,
                  firstDate: DateTime(_today.year - _yearsBack),
                  lastDate: DateTime(_today.year + _yearsAhead),
                  onChanged: (value) => setState(() => _nextDue = value ?? _nextDue),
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

Future<UpkeepKind?> showUpkeepTemplates(BuildContext context) {
  final l10n = context.l10n;
  return showModalBottomSheet<UpkeepKind>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm),
            child: Text(l10n.upkeepTemplateTitle, style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final kind in UpkeepKind.templates)
            ListTile(
              leading: Icon(iconForKind(kind)),
              title: Text(kindLabel(l10n, kind)),
              subtitle: Text(intervalLabel(l10n, kind.defaultInterval)),
              onTap: () => Navigator.of(context).pop(kind),
            ),
          const Divider(),
          ListTile(
            leading: Icon(iconForKind(UpkeepKind.other)),
            title: Text(l10n.upkeepTemplateCustom),
            onTap: () => Navigator.of(context).pop(UpkeepKind.other),
          ),
        ],
      ),
    ),
  );
}
