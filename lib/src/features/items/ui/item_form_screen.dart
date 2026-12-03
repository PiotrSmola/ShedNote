// Form for adding or editing an item: name, home place with suggestions, note, optional icon and photo.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/field_limits.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/photos/photo_change.dart';
import '../../../core/photos/photo_storage.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/photo_field.dart';
import '../../../core/widgets/readable_width.dart';
import '../application/items_providers.dart';
import '../domain/item_draft.dart';
import '../domain/item_symbol.dart';
import 'widgets/item_symbol_picker.dart';
import 'widgets/item_symbols.dart';
import 'widgets/place_field.dart';

class ItemFormScreen extends ConsumerStatefulWidget {
  const ItemFormScreen({super.key, this.item});

  final Item? item;

  static Route<int> route({Item? item}) =>
      MaterialPageRoute(builder: (_) => ItemFormScreen(item: item), fullscreenDialog: true);

  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _place;
  late final TextEditingController _note;
  PhotoChange _photo = const KeepPhoto();
  ItemSymbol? _symbol;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.item?.name);
    _place = TextEditingController(text: widget.item?.homePlace);
    _note = TextEditingController(text: widget.item?.note);
    _symbol = ItemSymbol.fromKey(widget.item?.icon);
  }

  @override
  void dispose() {
    _name.dispose();
    _place.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      final id = await ref
          .read(itemEditorProvider)
          .save(
            ItemDraft(
              name: _name.text,
              homePlace: _place.text,
              note: _note.text,
              photo: _photo,
              symbol: _symbol,
            ),
            id: widget.item?.id,
          );
      if (mounted) navigator.pop(id);
    } on PhotoImportException {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.photoSaveFailed),
          action: SnackBarAction(label: l10n.actionRetry, onPressed: _save),
        ),
      );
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
          title: Text(widget.item == null ? l10n.itemNew : l10n.itemEdit),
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
                  autofocus: widget.item == null,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: FieldLimits.shortText,
                  decoration: InputDecoration(
                    labelText: l10n.itemNameLabel,
                    hintText: l10n.itemNameHint,
                    counterText: '',
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty ? l10n.itemNameRequired : null,
                ),
                const SizedBox(height: AppSpacing.md),
                PlaceField(controller: _place),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _note,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: FieldLimits.longText,
                  decoration: InputDecoration(labelText: l10n.itemNoteLabel, counterText: ''),
                ),
                const SizedBox(height: AppSpacing.lg),
                ItemSymbolField(symbol: _symbol, onChanged: (symbol) => setState(() => _symbol = symbol)),
                const SizedBox(height: AppSpacing.lg),
                PhotoField(
                  storedPath: widget.item?.photoPath,
                  change: _photo,
                  onChanged: (change) => setState(() => _photo = change),
                  placeholderIcon: iconForSymbol(_symbol),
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
