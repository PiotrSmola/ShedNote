// Circuits tab: list of switchboards with their photo and number of circuits, plus "Add switchboard".

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/stored_photo.dart';
import '../application/circuits_providers.dart';
import 'board_form_screen.dart';
import 'board_screen.dart';

class CircuitsTab extends ConsumerWidget {
  const CircuitsTab({super.key});

  Future<void> _add(BuildContext context) async {
    final navigator = Navigator.of(context);
    final id = await navigator.push(BoardFormScreen.route());
    if (id != null) await navigator.push(BoardScreen.route(id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final boards = ref.watch(boardsProvider);
    final hasBoards = boards.value?.isNotEmpty ?? false;

    return Scaffold(
      floatingActionButton: hasBoards
          ? FloatingActionButton.extended(
              heroTag: 'boards-add',
              onPressed: () => _add(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.boardsAdd),
            )
          : null,
      body: boards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(l10n.loadFailed)),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.electrical_services_outlined,
                message: l10n.boardsEmpty,
                actionLabel: l10n.boardsAddFirst,
                onAction: () => _add(context),
              )
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final overview = list[index];
                  return ListTile(
                    onTap: () => Navigator.of(context).push(BoardScreen.route(overview.board.id)),
                    leading: StoredPhoto(
                      relativePath: overview.board.photoPath,
                      placeholderIcon: Icons.electrical_services_outlined,
                      size: AppSpacing.thumbnail,
                    ),
                    title: Text(overview.board.name),
                    subtitle: Text(l10n.boardCircuitCount(overview.circuitCount)),
                    trailing: const Icon(Icons.chevron_right),
                  );
                },
              ),
      ),
    );
  }
}
