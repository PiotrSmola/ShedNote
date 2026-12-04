// One switchboard: the zoomable photo with numbered markers above (or, in landscape, beside) the list of
// circuits. Tapping a row or marker selects the circuit; "Mark on photo" switches to placement mode where
// the next photo tap sets its position. The menu prints the board as an A4 sheet or shares it as PDF or PNG.

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/paper/paper_job.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/board_sheet.dart';
import '../application/circuits_providers.dart';
import 'board_form_screen.dart';
import 'circuit_form_screen.dart';
import 'widgets/board_photo_viewer.dart';

enum _BoardAction { print, sharePdf, sharePng, edit, delete }

enum _CircuitAction { edit, place, delete }

class BoardScreen extends ConsumerStatefulWidget {
  const BoardScreen({super.key, required this.boardId, this.highlightCircuitId});

  final int boardId;
  final int? highlightCircuitId;

  static Route<void> route(int boardId, {int? highlightCircuitId}) => MaterialPageRoute(
    builder: (_) => BoardScreen(boardId: boardId, highlightCircuitId: highlightCircuitId),
  );

  @override
  ConsumerState<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends ConsumerState<BoardScreen> {
  static const double _estimatedRowExtent = 72;

  final Map<int, GlobalKey> _rowKeys = {};
  final ScrollController _listScroll = ScrollController();
  List<Circuit> _circuits = const [];
  int? _selectedId;
  int? _placingId;
  bool _revealedHighlight = false;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.highlightCircuitId;
  }

  @override
  void dispose() {
    _listScroll.dispose();
    super.dispose();
  }

  GlobalKey _rowKey(int id) => _rowKeys.putIfAbsent(id, GlobalKey.new);

  void _reveal(int id, {bool retry = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final rowContext = _rowKeys[id]?.currentContext;
      if (rowContext != null && rowContext.mounted) {
        Scrollable.ensureVisible(rowContext, duration: const Duration(milliseconds: 200), alignment: 0.3);
        return;
      }
      final index = _circuits.indexWhere((c) => c.id == id);
      if (!retry || index < 0 || !_listScroll.hasClients) return;
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final position = _listScroll.position;
      _listScroll.jumpTo((index * _estimatedRowExtent * scale).clamp(0.0, position.maxScrollExtent));
      _reveal(id, retry: false);
    });
  }

  void _select(int id) {
    setState(() => _selectedId = id);
    _reveal(id);
  }

  Future<void> _onBoardAction(Board board, _BoardAction action) async {
    final navigator = Navigator.of(context);
    final l10n = context.l10n;
    final exporter = ref.read(boardSheetExporterProvider);
    Future<void> export(Future<void> Function() run) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await ref.read(paperJobProvider.notifier).run(run);
      } catch (_) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.paperFailed)));
      }
    }

    switch (action) {
      case _BoardAction.print:
        await export(() => exporter.printSheet(board.id, l10n));
      case _BoardAction.sharePdf:
        await export(() => exporter.sharePdf(board.id, l10n));
      case _BoardAction.sharePng:
        await export(() => exporter.sharePng(board.id, l10n));
      case _BoardAction.edit:
        await navigator.push(BoardFormScreen.route(board: board));
      case _BoardAction.delete:
        final messenger = ScaffoldMessenger.of(context);
        final message = context.l10n.deleteFailed;
        if (!await confirmDelete(context, board.name)) return;
        try {
          await ref.read(boardEditorProvider).delete(board.id);
          if (mounted) navigator.pop();
        } catch (_) {
          messenger.showSnackBar(SnackBar(content: Text(message)));
        }
    }
  }

  Future<void> _addCircuit(bool hasPhoto) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.loadFailed;
    final int number;
    try {
      number = await ref.read(boardsRepositoryProvider).nextCircuitNumber(widget.boardId);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    if (!mounted) return;
    final id = await navigator.push(
      CircuitFormScreen.route(boardId: widget.boardId, suggestedNumber: number),
    );
    if (id == null || !mounted) return;
    setState(() {
      _selectedId = id;
      _placingId = hasPhoto ? id : null;
    });
    _reveal(id);
  }

  Future<void> _onCircuitAction(Circuit circuit, _CircuitAction action) async {
    switch (action) {
      case _CircuitAction.edit:
        await Navigator.of(context).push(CircuitFormScreen.route(boardId: widget.boardId, circuit: circuit));
      case _CircuitAction.place:
        setState(() {
          _selectedId = circuit.id;
          _placingId = circuit.id;
        });
      case _CircuitAction.delete:
        final messenger = ScaffoldMessenger.of(context);
        final message = context.l10n.deleteFailed;
        if (!await confirmDelete(context, circuit.name)) return;
        try {
          await ref.read(boardsRepositoryProvider).deleteCircuit(circuit.id);
          if (!mounted) return;
          setState(() {
            if (_placingId == circuit.id) _placingId = null;
            if (_selectedId == circuit.id) _selectedId = null;
          });
        } catch (_) {
          messenger.showSnackBar(SnackBar(content: Text(message)));
        }
    }
  }

  Future<void> _onPhotoTap(Offset point) async {
    final placing = _placingId;
    if (placing == null) {
      setState(() => _selectedId = null);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.saveFailed;
    setState(() => _placingId = null);
    try {
      await ref.read(boardsRepositoryProvider).placeCircuit(placing, point);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final board = ref.watch(boardProvider(widget.boardId));
    final circuits = ref.watch(circuitsProvider(widget.boardId));

    if (board.isLoading || circuits.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (board.hasError || circuits.hasError) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.loadFailed)),
      );
    }
    final current = board.value;
    if (current == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.boardNotFound)),
      );
    }
    final list = circuits.value ?? const <Circuit>[];
    _circuits = list;
    final placing = list.where((c) => c.id == _placingId).firstOrNull;
    final photoPath = current.photoPath;
    final hasPhoto = photoPath != null;
    final highlight = widget.highlightCircuitId;
    if (!_revealedHighlight && highlight != null) {
      _revealedHighlight = true;
      _reveal(highlight);
    }

    final circuitList = _CircuitList(
      circuits: list,
      hasPhoto: hasPhoto,
      selectedId: _selectedId,
      rowKey: _rowKey,
      controller: _listScroll,
      onTap: (circuit) => _select(circuit.id),
      onAction: _onCircuitAction,
      onAddPhoto: () => _onBoardAction(current, _BoardAction.edit),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(current.name),
        actions: [
          PopupMenuButton<_BoardAction>(
            tooltip: l10n.actionMore,
            onSelected: (action) => _onBoardAction(current, action),
            itemBuilder: (_) => [
              PopupMenuItem(value: _BoardAction.print, child: Text(l10n.actionPrintPdf)),
              PopupMenuItem(value: _BoardAction.sharePdf, child: Text(l10n.actionSharePdf)),
              PopupMenuItem(value: _BoardAction.sharePng, child: Text(l10n.actionSharePng)),
              const PopupMenuDivider(),
              PopupMenuItem(value: _BoardAction.edit, child: Text(l10n.actionEdit)),
              PopupMenuItem(value: _BoardAction.delete, child: Text(l10n.actionDelete)),
            ],
          ),
        ],
      ),
      floatingActionButton: placing == null
          ? FloatingActionButton.extended(
              heroTag: 'circuits-add',
              onPressed: () => _addCircuit(hasPhoto),
              icon: const Icon(Icons.add),
              label: Text(l10n.circuitAdd),
            )
          : null,
      body: SafeArea(
        top: false,
        child: !hasPhoto
            ? circuitList
            : LayoutBuilder(
                builder: (context, constraints) {
                  final viewer = Stack(
                    children: [
                      Positioned.fill(
                        child: ColoredBox(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          child: BoardPhotoViewer(
                            file: ref.watch(photoStorageProvider).resolve(photoPath),
                            imageSize: _storedSize(current),
                            circuits: list,
                            highlightedId: _selectedId,
                            placing: placing != null,
                            onMarkerTap: (circuit) => _select(circuit.id),
                            onPhotoTap: _onPhotoTap,
                          ),
                        ),
                      ),
                      if (placing != null)
                        _PlacementBanner(
                          number: placing.number,
                          onCancel: () => setState(() => _placingId = null),
                        ),
                    ],
                  );
                  if (constraints.maxWidth > constraints.maxHeight * 1.2) {
                    return Row(
                      children: [
                        Expanded(flex: 3, child: viewer),
                        const VerticalDivider(width: 1),
                        Expanded(flex: 2, child: circuitList),
                      ],
                    );
                  }
                  final height = constraints.maxHeight;
                  final photoHeight = math.min(
                    math.max(height * 0.5, AppSpacing.detailPhotoHeight),
                    height * 0.6,
                  );
                  return Column(
                    children: [
                      SizedBox(height: photoHeight, child: viewer),
                      const Divider(),
                      Expanded(child: circuitList),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Size? _storedSize(Board board) {
    final width = board.photoWidth;
    final height = board.photoHeight;
    return width == null || height == null || width <= 0 || height <= 0
        ? null
        : Size(width.toDouble(), height.toDouble());
  }
}

class _PlacementBanner extends StatelessWidget {
  const _PlacementBanner({required this.number, required this.onCancel});

  final int number;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Positioned(
      left: AppSpacing.sm,
      right: AppSpacing.sm,
      top: AppSpacing.sm,
      child: Material(
        color: theme.colorScheme.inverseSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.md),
          child: Row(
            children: [
              Icon(Icons.touch_app_outlined, color: theme.colorScheme.onInverseSurface),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.circuitPlacingHint(number),
                  style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onInverseSurface),
                ),
              ),
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.inversePrimary),
                child: Text(l10n.actionCancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircuitList extends StatelessWidget {
  const _CircuitList({
    required this.circuits,
    required this.hasPhoto,
    required this.selectedId,
    required this.rowKey,
    required this.controller,
    required this.onTap,
    required this.onAction,
    required this.onAddPhoto,
  });

  final List<Circuit> circuits;
  final bool hasPhoto;
  final int? selectedId;
  final GlobalKey Function(int id) rowKey;
  final ScrollController controller;
  final ValueChanged<Circuit> onTap;
  final void Function(Circuit circuit, _CircuitAction action) onAction;
  final VoidCallback onAddPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final styles = AppTextStyles.of(context);

    final noPhotoHint = hasPhoto
        ? null
        : Card(
            margin: const EdgeInsets.all(AppSpacing.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.add_a_photo_outlined, color: theme.colorScheme.primary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text(l10n.boardNoPhoto, style: theme.textTheme.bodyLarge)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(onPressed: onAddPhoto, child: Text(l10n.boardAddPhoto)),
                  ),
                ],
              ),
            ),
          );

    if (circuits.isEmpty) {
      return ListView(
        controller: controller,
        padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
        children: [
          ?noPhotoHint,
          EmptyState(icon: Icons.bolt_outlined, message: l10n.circuitsEmpty),
        ],
      );
    }

    final offset = noPhotoHint == null ? 0 : 1;
    return ListView.separated(
      controller: controller,
      padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
      itemCount: circuits.length + offset,
      separatorBuilder: (_, index) => index < offset ? const SizedBox.shrink() : const Divider(),
      itemBuilder: (context, index) {
        if (index < offset) return noPhotoHint!;
        final circuit = circuits[index - offset];
        return ListTile(
          key: rowKey(circuit.id),
          selected: circuit.id == selectedId,
          selectedTileColor: theme.colorScheme.primaryContainer,
          selectedColor: theme.colorScheme.onPrimaryContainer,
          onTap: () => onTap(circuit),
          leading: CircuitMarker(number: circuit.number, highlighted: circuit.id == selectedId),
          title: Text(circuit.name),
          subtitle: _subtitle(context, circuit, styles),
          trailing: PopupMenuButton<_CircuitAction>(
            tooltip: l10n.actionMore,
            onSelected: (action) => onAction(circuit, action),
            itemBuilder: (_) => [
              PopupMenuItem(value: _CircuitAction.edit, child: Text(l10n.actionEdit)),
              if (hasPhoto)
                PopupMenuItem(
                  value: _CircuitAction.place,
                  child: Text(circuit.x == null ? l10n.circuitPlace : l10n.circuitMove),
                ),
              PopupMenuItem(value: _CircuitAction.delete, child: Text(l10n.actionDelete)),
            ],
          ),
        );
      },
    );
  }

  Widget? _subtitle(BuildContext context, Circuit circuit, AppTextStyles styles) {
    final notPlaced = hasPhoto && circuit.x == null;
    if (circuit.area.isEmpty && circuit.feeds.isEmpty && !notPlaced) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (circuit.area.isNotEmpty) Text(circuit.area, style: styles.fieldLabel),
        if (circuit.feeds.isNotEmpty) Text(circuit.feeds),
        if (notPlaced) Text(context.l10n.circuitNotPlaced, style: styles.highlightedSubtitle),
      ],
    );
  }
}
