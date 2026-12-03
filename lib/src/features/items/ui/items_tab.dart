// Items tab: alphabetical list of own items with their current location, place filter chips and the
// "Add item" action.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/items_providers.dart';
import '../domain/item_overview.dart';
import '../domain/place_filter.dart';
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
            : _FilteredItems(items: list),
      ),
    );
  }
}

class _FilteredItems extends ConsumerWidget {
  const _FilteredItems({required this.items});

  final List<ItemOverview> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final places = placesOf(items);
    final selected = effectivePlace(ref.watch(itemPlaceFilterProvider), places);
    final visible = filterByPlace(items, selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (places.length > 1)
          _PlaceChips(
            places: places,
            selected: selected,
            onSelected: ref.read(itemPlaceFilterProvider.notifier).select,
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
            itemCount: visible.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final overview = visible[index];
              return ItemTile(
                overview: overview,
                onTap: () => Navigator.of(context).push(ItemDetailScreen.route(overview.item.id)),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PlaceChips extends StatelessWidget {
  const _PlaceChips({required this.places, required this.selected, required this.onSelected});

  final List<String> places;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget chip(String label, String? place) => Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected == place,
        showCheckmark: false,
        onSelected: (_) => onSelected(place),
      ),
    );
    return Semantics(
      container: true,
      label: l10n.itemsFilterLabel,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
        child: Row(
          children: [chip(l10n.itemsFilterAll, null), for (final place in places) chip(place, place)],
        ),
      ),
    );
  }
}
