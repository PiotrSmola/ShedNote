// Form for adding or editing a circuit: breaker number, name, room or part of the house and what it
// powers. Editing keeps the marker.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/field_limits.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../core/widgets/suggestion_field.dart';
import '../application/circuits_providers.dart';
import '../domain/circuit_drafts.dart';

class CircuitFormScreen extends ConsumerStatefulWidget {
  const CircuitFormScreen({super.key, required this.boardId, this.circuit, this.suggestedNumber = 1});

  final int boardId;
  final Circuit? circuit;
  final int suggestedNumber;

  static const int maxNumber = 999;

  static Route<int> route({required int boardId, Circuit? circuit, int suggestedNumber = 1}) =>
      MaterialPageRoute(
        builder: (_) =>
            CircuitFormScreen(boardId: boardId, circuit: circuit, suggestedNumber: suggestedNumber),
        fullscreenDialog: true,
      );

  @override
  ConsumerState<CircuitFormScreen> createState() => _CircuitFormScreenState();
}

class _CircuitFormScreenState extends ConsumerState<CircuitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _name;
  late final TextEditingController _area;
  late final TextEditingController _feeds;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final circuit = widget.circuit;
    _number = TextEditingController(text: '${circuit?.number ?? widget.suggestedNumber}');
    _name = TextEditingController(text: circuit?.name);
    _area = TextEditingController(text: circuit?.area);
    _feeds = TextEditingController(text: circuit?.feeds);
  }

  @override
  void dispose() {
    _number.dispose();
    _name.dispose();
    _area.dispose();
    _feeds.dispose();
    super.dispose();
  }

  int? get _parsedNumber {
    final value = int.tryParse(_number.text.trim());
    return value == null || value < 1 || value > CircuitFormScreen.maxNumber ? null : value;
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.circuit;
    final position = existing?.x != null && existing?.y != null ? Offset(existing!.x!, existing.y!) : null;
    final draft = CircuitDraft(
      number: _parsedNumber!,
      name: _name.text,
      area: _area.text,
      feeds: _feeds.text,
      position: position,
    );
    setState(() => _saving = true);
    try {
      final repository = ref.read(boardsRepositoryProvider);
      final int id;
      if (existing == null) {
        id = await repository.insertCircuit(widget.boardId, draft);
      } else {
        await repository.updateCircuit(existing.id, draft);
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
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.circuit == null ? l10n.circuitNew : l10n.circuitEdit),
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
                  controller: _number,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(labelText: l10n.circuitNumberLabel),
                  validator: (_) => _parsedNumber == null ? l10n.circuitNumberInvalid : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _name,
                  autofocus: widget.circuit == null,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: FieldLimits.shortText,
                  decoration: InputDecoration(
                    labelText: l10n.circuitNameLabel,
                    hintText: l10n.circuitNameHint,
                    counterText: '',
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty ? l10n.circuitNameRequired : null,
                ),
                const SizedBox(height: AppSpacing.md),
                SuggestionField(
                  controller: _area,
                  suggestions: ref.watch(circuitAreasProvider).value ?? const [],
                  label: l10n.circuitAreaLabel,
                  hint: l10n.circuitAreaHint,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _feeds,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: FieldLimits.longText,
                  decoration: InputDecoration(
                    labelText: l10n.circuitFeedsLabel,
                    hintText: l10n.circuitFeedsHint,
                    counterText: '',
                  ),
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
