// Form for adding or editing a switchboard: its name and the photo that circuit markers are placed on.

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
import '../application/circuits_providers.dart';
import '../domain/circuit_drafts.dart';

class BoardFormScreen extends ConsumerStatefulWidget {
  const BoardFormScreen({super.key, this.board});

  final Board? board;

  static Route<int> route({Board? board}) =>
      MaterialPageRoute(builder: (_) => BoardFormScreen(board: board), fullscreenDialog: true);

  @override
  ConsumerState<BoardFormScreen> createState() => _BoardFormScreenState();
}

class _BoardFormScreenState extends ConsumerState<BoardFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  PhotoChange _photo = const KeepPhoto();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.board?.name);
  }

  @override
  void dispose() {
    _name.dispose();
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
          .read(boardEditorProvider)
          .save(
            BoardDraft(name: _name.text, photo: _photo),
            id: widget.board?.id,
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
    final theme = Theme.of(context);
    final replacesPhoto = widget.board?.photoPath != null && _photo is! KeepPhoto;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.board == null ? l10n.boardNew : l10n.boardEdit),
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
                  autofocus: widget.board == null,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: FieldLimits.shortText,
                  decoration: InputDecoration(
                    labelText: l10n.boardNameLabel,
                    hintText: l10n.boardNameHint,
                    counterText: '',
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty ? l10n.boardNameRequired : null,
                ),
                const SizedBox(height: AppSpacing.lg),
                PhotoField(
                  storedPath: widget.board?.photoPath,
                  change: _photo,
                  onChanged: (change) => setState(() => _photo = change),
                  placeholderIcon: Icons.electrical_services_outlined,
                ),
                if (replacesPhoto) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: theme.colorScheme.primary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text(l10n.boardPhotoResetsMarkers, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ],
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
