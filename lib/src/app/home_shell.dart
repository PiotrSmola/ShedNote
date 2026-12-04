// Main screen with the Start, Items, Loans, Upkeep and Circuits tabs, each keeping its own state, plus the
// shared app bar with search and settings (and, on Items, printing or sharing the inventory). Navigation
// adapts to the window: a bottom bar on compact widths, a side rail from 600 dp (scrolling when the window is
// too short for all tabs) and a rail with labels from 1200 dp. Content stays clear of display cutouts and the
// system gesture area on every side.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/paper/paper_job.dart';
import '../features/circuits/ui/circuits_tab.dart';
import '../features/home/ui/home_tab.dart';
import '../features/items/application/inventory_sheet.dart';
import '../features/items/ui/items_tab.dart';
import '../features/loans/ui/loans_tab.dart';
import '../features/search/ui/search_screen.dart';
import '../features/settings/ui/settings_screen.dart';
import '../features/upkeep/ui/upkeep_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static const double railWidth = 600;
  static const double extendedRailWidth = 1200;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _Destination {
  const _Destination(this.icon, this.selectedIcon, this.label);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _open(HomeDestination destination) => setState(
    () => _index = switch (destination) {
      HomeDestination.items => 1,
      HomeDestination.loans => 2,
      HomeDestination.upkeep => 3,
      HomeDestination.circuits => 4,
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final destinations = [
      _Destination(Icons.today_outlined, Icons.today, l10n.tabHome),
      _Destination(Icons.inventory_2_outlined, Icons.inventory_2, l10n.tabItems),
      _Destination(Icons.swap_horiz_outlined, Icons.swap_horiz, l10n.tabLoans),
      _Destination(Icons.event_repeat_outlined, Icons.event_repeat, l10n.tabUpkeep),
      _Destination(Icons.electrical_services_outlined, Icons.electrical_services, l10n.tabCircuits),
    ];
    final body = IndexedStack(
      index: _index,
      children: [
        HomeTab(onOpen: _open),
        const ItemsTab(),
        const LoansTab(),
        const UpkeepTab(),
        const CircuitsTab(),
      ],
    );
    final appBar = AppBar(
      title: Text(_index == 0 ? l10n.appTitle : destinations[_index].label),
      actions: [
        if (_index == 1) const _InventoryMenu(),
        IconButton(
          tooltip: l10n.actionSearch,
          icon: const Icon(Icons.search),
          onPressed: () => Navigator.of(context).push(SearchScreen.route()),
        ),
        IconButton(
          tooltip: l10n.actionSettings,
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.of(context).push(SettingsScreen.route()),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < HomeShell.railWidth) {
          return Scaffold(
            appBar: appBar,
            body: SafeArea(top: false, bottom: false, child: body),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (index) => setState(() => _index = index),
              destinations: [
                for (final d in destinations)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: d.label,
                  ),
              ],
            ),
          );
        }
        final extended = width >= HomeShell.extendedRailWidth;
        return Scaffold(
          appBar: appBar,
          body: Row(
            children: [
              SafeArea(
                right: false,
                top: false,
                child: LayoutBuilder(
                  builder: (context, rail) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: rail.maxHeight),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: _index,
                          extended: extended,
                          labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                          onDestinationSelected: (index) => setState(() => _index = index),
                          destinations: [
                            for (final d in destinations)
                              NavigationRailDestination(
                                icon: Icon(d.icon),
                                selectedIcon: Icon(d.selectedIcon),
                                label: Text(d.label),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: true,
                  child: SafeArea(top: false, child: body),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

enum _InventoryAction { print, sharePdf }

class _InventoryMenu extends ConsumerWidget {
  const _InventoryMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return PopupMenuButton<_InventoryAction>(
      tooltip: l10n.inventoryTitle,
      icon: const Icon(Icons.print_outlined),
      onSelected: (action) async {
        final messenger = ScaffoldMessenger.of(context);
        final exporter = ref.read(inventoryExporterProvider);
        try {
          await ref
              .read(paperJobProvider.notifier)
              .run(
                () => switch (action) {
                  _InventoryAction.print => exporter.printSheet(l10n),
                  _InventoryAction.sharePdf => exporter.sharePdf(l10n),
                },
              );
        } catch (_) {
          messenger.showSnackBar(SnackBar(content: Text(l10n.paperFailed)));
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: _InventoryAction.print, child: Text(l10n.actionPrintPdf)),
        PopupMenuItem(value: _InventoryAction.sharePdf, child: Text(l10n.actionSharePdf)),
      ],
    );
  }
}
