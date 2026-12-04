// Items tab: alphabetical list of own items with their current location, place filter chips and the
// "Add item" action. Wide windows show the selected item's details beside the list.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/pane_split.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_detail_layout.dart';
import '../application/items_providers.dart';
import '../domain/item_overview.dart';
import '../domain/place_filter.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'widgets/item_tile.dart';

class ItemsTab extends ConsumerStatefulWidget {
  const ItemsTab({super.key});

  @override
  ConsumerState<ItemsTab> createState() => _ItemsTabState();
}

class _ItemsTabState extends ConsumerState<ItemsTab> {
  int? _selectedId;

  void _add() => Navigator.of(context).push(ItemFormScreen.route());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = ref.watch(itemsProvider);
    final hasItems = items.value?.isNotEmpty ?? false;

    return LayoutBuilder(
      builder: (context, constraints) {
        final split =
            hasItems && PaneSplit.fits(constraints.maxWidth, features: MediaQuery.displayFeaturesOf(context));
        void open(int id) {
          if (split) {
            setState(() => _selectedId = id);
          } else {
            Navigator.of(context).push(ItemDetailScreen.route(id));
          }
        }

        final selected = _selectedId;
        return Scaffold(
          floatingActionButtonLocation: split ? FloatingActionButtonLocation.startFloat : null,
          floatingActionButton: hasItems
              ? FloatingActionButton.extended(
                  heroTag: 'items-add',
                  onPressed: _add,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.itemsAdd),
                )
              : null,
          body: items.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text(l10n.loadFailed)),
            data: (list) {
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.inventory_2_outlined,
                  message: l10n.itemsEmpty,
                  actionLabel: l10n.itemsAddFirst,
                  onAction: _add,
                );
              }
              final listPane = _FilteredItems(items: list, selectedId: split ? selected : null, onOpen: open);
              if (!split) return listPane;
              return ListDetailLayout(
                list: listPane,
                detail: selected == null
                    ? EmptyState(icon: Icons.inventory_2_outlined, message: l10n.itemsSelectHint)
                    : ItemDetailScreen(
                        key: ValueKey(selected),
                        itemId: selected,
                        onClosed: () => setState(() => _selectedId = null),
                      ),
              );
            },
          ),
        );
      },
    );
  }
}

class _FilteredItems extends ConsumerWidget {
  const _FilteredItems({required this.items, required this.selectedId, required this.onOpen});

  final List<ItemOverview> items;
  final int? selectedId;
  final ValueChanged<int> onOpen;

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
                selected: overview.item.id == selectedId,
                onTap: () => onOpen(overview.item.id),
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
