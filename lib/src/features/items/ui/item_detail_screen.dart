// Item details: photo, current status, home place and note, with edit and delete in the overflow menu.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../core/widgets/stored_photo.dart';
import '../application/item_detail_sections.dart';
import '../application/items_providers.dart';
import '../domain/item_errors.dart';
import '../domain/item_overview.dart';
import '../domain/item_symbol.dart';
import 'item_form_screen.dart';
import 'widgets/item_status_chip.dart';
import 'widgets/item_symbols.dart';

enum _ItemAction { edit, delete }

class ItemDetailScreen extends ConsumerWidget {
  const ItemDetailScreen({super.key, required this.itemId, this.onClosed});

  final int itemId;
  final VoidCallback? onClosed;

  static Route<void> route(int itemId) => MaterialPageRoute(builder: (_) => ItemDetailScreen(itemId: itemId));

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    ItemOverview overview,
    _ItemAction action,
  ) async {
    switch (action) {
      case _ItemAction.edit:
        await Navigator.of(context).push(ItemFormScreen.route(item: overview.item));
      case _ItemAction.delete:
        final l10n = context.l10n;
        final messenger = ScaffoldMessenger.of(context);
        final navigator = Navigator.of(context);
        if (overview.isLent) {
          messenger.showSnackBar(SnackBar(content: Text(l10n.itemDeleteBlocked)));
          return;
        }
        if (!await confirmDelete(context, overview.item.name)) return;
        try {
          await ref.read(itemEditorProvider).delete(itemId);
          if (!context.mounted) return;
          final closed = onClosed;
          if (closed != null) {
            closed();
          } else {
            navigator.pop();
          }
        } on ItemHasActiveLoanException {
          messenger.showSnackBar(SnackBar(content: Text(l10n.itemDeleteBlocked)));
        } catch (_) {
          messenger.showSnackBar(SnackBar(content: Text(l10n.deleteFailed)));
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final overview = ref.watch(itemProvider(itemId));

    return overview.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.loadFailed)),
      ),
      data: (overview) {
        if (overview == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.itemNotFound)),
          );
        }
        final item = overview.item;
        final symbol = ItemSymbol.fromKey(item.icon);
        return Scaffold(
          appBar: AppBar(
            title: Text(item.name),
            actions: [
              PopupMenuButton<_ItemAction>(
                tooltip: l10n.actionMore,
                onSelected: (action) => _onAction(context, ref, overview, action),
                itemBuilder: (_) => [
                  PopupMenuItem(value: _ItemAction.edit, child: Text(l10n.actionEdit)),
                  PopupMenuItem(value: _ItemAction.delete, child: Text(l10n.actionDelete)),
                ],
              ),
            ],
          ),
          body: ReadableWidth(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (item.photoPath != null) ...[
                  StoredPhoto(
                    relativePath: item.photoPath,
                    placeholderIcon: iconForSymbol(ItemSymbol.fromKey(item.icon)),
                    height: AppSpacing.detailPhotoHeight,
                    semanticLabel: l10n.photoOf(item.name),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Row(
                  children: [
                    if (item.photoPath == null && symbol != null) ...[
                      Icon(
                        iconForSymbol(symbol),
                        color: Theme.of(context).colorScheme.primary,
                        semanticLabel: symbolLabel(l10n, symbol),
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Flexible(child: ItemStatusChip(overview: overview)),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _Section(label: l10n.itemHomePlace, value: item.homePlace),
                if (item.note.isNotEmpty) _Section(label: l10n.itemNote, value: item.note),
                for (final section in ref.watch(itemDetailSectionsProvider)) ...[
                  const SizedBox(height: AppSpacing.sm),
                  section(context, overview),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.of(context).fieldLabel),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
