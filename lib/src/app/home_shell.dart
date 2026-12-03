// Main screen with the bottom navigation: Items, Loans and Circuits tabs, each keeping its own state,
// plus the shared app bar with search and settings.

import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/widgets/empty_state.dart';
import '../features/items/ui/items_tab.dart';
import '../features/loans/ui/loans_tab.dart';
import '../features/search/ui/search_screen.dart';
import '../features/settings/ui/settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titles = [l10n.tabItems, l10n.tabLoans, l10n.tabCircuits];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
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
      ),
      body: IndexedStack(
        index: _index,
        children: [
          const ItemsTab(),
          const LoansTab(),
          EmptyState(icon: Icons.electrical_services_outlined, message: l10n.circuitsComingSoon),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            selectedIcon: const Icon(Icons.inventory_2),
            label: l10n.tabItems,
          ),
          NavigationDestination(
            icon: const Icon(Icons.swap_horiz_outlined),
            selectedIcon: const Icon(Icons.swap_horiz),
            label: l10n.tabLoans,
          ),
          NavigationDestination(
            icon: const Icon(Icons.electrical_services_outlined),
            selectedIcon: const Icon(Icons.electrical_services),
            label: l10n.tabCircuits,
          ),
        ],
      ),
    );
  }
}
