// Global search screen: one field, results grouped into Items and Loans, each opening its details.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/search/fold_for_search.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../items/ui/item_detail_screen.dart';
import '../../items/ui/widgets/item_tile.dart';
import '../../loans/ui/loan_detail_screen.dart';
import '../../loans/ui/widgets/loan_tile.dart';
import '../application/search_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  static Route<void> route() => MaterialPageRoute(builder: (_) => const SearchScreen());

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
          onChanged: (value) => setState(() => _query = foldForSearch(value)),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              tooltip: l10n.actionClear,
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                _controller.clear();
                _query = '';
              }),
            ),
        ],
      ),
      body: _query.isEmpty
          ? EmptyState(icon: Icons.search, message: l10n.searchPrompt)
          : _SearchResults(query: _query, rawQuery: _controller.text.trim()),
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query, required this.rawQuery});

  final String query;
  final String rawQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = ref.watch(itemSearchProvider(query));
    final loans = ref.watch(loanSearchProvider(query));
    if (items.isLoading || loans.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (items.hasError || loans.hasError) {
      return Center(child: Text(l10n.loadFailed));
    }
    final itemHits = items.value ?? const [];
    final loanHits = loans.value ?? const [];
    if (itemHits.isEmpty && loanHits.isEmpty) {
      return EmptyState(icon: Icons.search_off, message: l10n.searchNoResults(rawQuery));
    }

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [
        if (itemHits.isNotEmpty) ...[
          header(l10n.tabItems),
          for (final hit in itemHits)
            ItemTile(
              overview: hit,
              onTap: () => Navigator.of(context).push(ItemDetailScreen.route(hit.item.id)),
            ),
        ],
        if (loanHits.isNotEmpty) ...[
          header(l10n.tabLoans),
          for (final loan in loanHits)
            LoanTile(loan: loan, onTap: () => Navigator.of(context).push(LoanDetailScreen.route(loan.id))),
        ],
      ],
    );
  }
}
