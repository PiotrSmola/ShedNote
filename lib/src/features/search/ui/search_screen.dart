// Global search screen: one field, results grouped into Items, Loans, Upkeep and Circuits, each opening its
// details.
// While a new query loads, the previous results stay visible.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/search/fold_for_search.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/readable_width.dart';
import '../../../core/widgets/stored_photo.dart';
import '../../circuits/ui/board_screen.dart';
import '../../circuits/ui/widgets/board_photo_viewer.dart';
import '../../items/domain/item_overview.dart';
import '../../items/ui/item_detail_screen.dart';
import '../../items/ui/widgets/item_tile.dart';
import '../../loans/ui/loan_detail_screen.dart';
import '../../loans/ui/widgets/loan_tile.dart';
import '../../upkeep/ui/upkeep_detail_screen.dart';
import '../../upkeep/ui/widgets/upkeep_tile.dart';
import '../application/search_providers.dart';
import '../domain/circuit_hit.dart';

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
      body: ReadableWidth(
        child: _query.isEmpty
            ? EmptyState(icon: Icons.search, message: l10n.searchPrompt)
            : _SearchResults(query: _query, rawQuery: _controller.text.trim()),
      ),
    );
  }
}

class _SearchResults extends ConsumerStatefulWidget {
  const _SearchResults({required this.query, required this.rawQuery});

  final String query;
  final String rawQuery;

  @override
  ConsumerState<_SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends ConsumerState<_SearchResults> {
  _Hits? _last;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = ref.watch(itemSearchProvider(widget.query));
    final loans = ref.watch(loanSearchProvider(widget.query));
    final upkeep = ref.watch(upkeepSearchProvider(widget.query));
    final circuits = ref.watch(circuitSearchProvider(widget.query));
    final boards = ref.watch(boardSearchProvider(widget.query));
    if (items.hasError || loans.hasError || upkeep.hasError || circuits.hasError || boards.hasError) {
      return Center(child: Text(l10n.loadFailed));
    }
    final ready = items.hasValue && loans.hasValue && upkeep.hasValue && circuits.hasValue && boards.hasValue;
    final hits = ready
        ? _Hits(
            widget.query,
            items.requireValue,
            loans.requireValue,
            upkeep.requireValue,
            boards.requireValue,
            circuits.requireValue,
          )
        : _last;
    if (hits == null) return const Center(child: CircularProgressIndicator());
    _last = hits;
    if (hits.isEmpty) {
      if (hits.query != widget.query) return const Center(child: CircularProgressIndicator());
      return EmptyState(icon: Icons.search_off, message: l10n.searchNoResults(widget.rawQuery));
    }

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [
        if (hits.items.isNotEmpty) ...[
          header(l10n.tabItems),
          for (final hit in hits.items)
            ItemTile(
              overview: hit,
              onTap: () => Navigator.of(context).push(ItemDetailScreen.route(hit.item.id)),
            ),
        ],
        if (hits.loans.isNotEmpty) ...[
          header(l10n.tabLoans),
          for (final loan in hits.loans)
            LoanTile(loan: loan, onTap: () => Navigator.of(context).push(LoanDetailScreen.route(loan.id))),
        ],
        if (hits.upkeep.isNotEmpty) ...[
          header(l10n.tabUpkeep),
          for (final task in hits.upkeep)
            UpkeepTile(
              task: task,
              onTap: () => Navigator.of(context).push(UpkeepDetailScreen.route(task.id)),
            ),
        ],
        if (hits.boards.isNotEmpty || hits.circuits.isNotEmpty) header(l10n.tabCircuits),
        for (final board in hits.boards)
          ListTile(
            leading: StoredPhoto(
              relativePath: board.photoPath,
              placeholderIcon: Icons.electrical_services_outlined,
              size: AppSpacing.thumbnail,
            ),
            title: Text(board.name),
            subtitle: Text(l10n.searchBoardHit),
            onTap: () => Navigator.of(context).push(BoardScreen.route(board.id)),
          ),
        if (hits.circuits.isNotEmpty) ...[
          for (final hit in hits.circuits)
            ListTile(
              leading: CircuitMarker(number: hit.circuit.number, highlighted: false),
              title: Text(hit.circuit.name),
              subtitle: Text(
                [
                  l10n.searchCircuitOn(hit.circuit.number, hit.board.name),
                  if (hit.circuit.area.isNotEmpty) hit.circuit.area,
                  if (hit.circuit.feeds.isNotEmpty) hit.circuit.feeds,
                ].join('\n'),
              ),
              isThreeLine: hit.circuit.feeds.isNotEmpty || hit.circuit.area.isNotEmpty,
              onTap: () =>
                  Navigator.of(context)
                      .push(BoardScreen.route(hit.board.id, highlightCircuitId: hit.circuit.id)),
            ),
        ],
      ],
    );
  }
}

class _Hits {
  const _Hits(this.query, this.items, this.loans, this.upkeep, this.boards, this.circuits);

  final String query;
  final List<ItemOverview> items;
  final List<Loan> loans;
  final List<UpkeepTask> upkeep;
  final List<Board> boards;
  final List<CircuitHit> circuits;

  bool get isEmpty => items.isEmpty && loans.isEmpty && upkeep.isEmpty && boards.isEmpty && circuits.isEmpty;
}
