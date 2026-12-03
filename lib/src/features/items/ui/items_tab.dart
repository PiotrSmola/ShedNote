// Items tab: alphabetical list of own items with their current location and the "Add item" action.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/items_providers.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'widgets/item_tile.dart';

class ItemsTab extends ConsumerWidget {
  const ItemsTab({super.key});

  void _add(BuildContext context) => Navigator.of(context).push(ItemFormScreen.route());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = ref.watch(itemsProvider);
    final hasItems = items.value?.isNotEmpty ?? false;

    return Scaffold(
      floatingActionButton: hasItems
          ? FloatingActionButton.extended(
              heroTag: 'items-add',
              onPressed: () => _add(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.itemsAdd),
            )
          : null,
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(l10n.loadFailed)),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.inventory_2_outlined,
                message: l10n.itemsEmpty,
                actionLabel: l10n.itemsAddFirst,
                onAction: () => _add(context),
              )
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final overview = list[index];
                  return ItemTile(
                    overview: overview,
                    onTap: () => Navigator.of(context).push(ItemDetailScreen.route(overview.item.id)),
                  );
                },
              ),
      ),
    );
  }
}
