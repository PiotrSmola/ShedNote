// Upkeep tab: schedules sorted by the next date (overdue first, finished one-offs last) with "Add upkeep",
// which starts from a template. Wide windows show the selected schedule beside the list.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/pane_split.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_detail_layout.dart';
import '../application/upkeep_providers.dart';
import 'upkeep_detail_screen.dart';
import 'upkeep_form_screen.dart';
import 'widgets/upkeep_tile.dart';

Future<void> addUpkeep(BuildContext context) async {
  final navigator = Navigator.of(context);
  final kind = await showUpkeepTemplates(context);
  if (kind != null) await navigator.push(UpkeepFormScreen.route(kind: kind));
}

class UpkeepTab extends ConsumerStatefulWidget {
  const UpkeepTab({super.key});

  @override
  ConsumerState<UpkeepTab> createState() => _UpkeepTabState();
}

class _UpkeepTabState extends ConsumerState<UpkeepTab> {
  int? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tasks = ref.watch(upkeepTasksProvider);
    final hasTasks = tasks.value?.isNotEmpty ?? false;

    return LayoutBuilder(
      builder: (context, constraints) {
        final split =
            hasTasks && PaneSplit.fits(constraints.maxWidth, features: MediaQuery.displayFeaturesOf(context));
        void open(int id) {
          if (split) {
            setState(() => _selectedId = id);
          } else {
            Navigator.of(context).push(UpkeepDetailScreen.route(id));
          }
        }

        final selected = _selectedId;
        return Scaffold(
          floatingActionButtonLocation: split ? FloatingActionButtonLocation.startFloat : null,
          floatingActionButton: hasTasks
              ? FloatingActionButton.extended(
                  heroTag: 'upkeep-add',
                  onPressed: () => addUpkeep(context),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.upkeepAdd),
                )
              : null,
          body: tasks.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text(l10n.loadFailed)),
            data: (list) {
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.event_repeat_outlined,
                  message: l10n.upkeepEmpty,
                  actionLabel: l10n.upkeepAddFirst,
                  onAction: () => addUpkeep(context),
                );
              }
              final listPane = ListView.separated(
                padding: const EdgeInsets.only(bottom: AppSpacing.listBottomInset),
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final task = list[index];
                  return UpkeepTile(
                    task: task,
                    selected: split && task.id == selected,
                    onTap: () => open(task.id),
                  );
                },
              );
              if (!split) return listPane;
              return ListDetailLayout(
                list: listPane,
                detail: selected == null
                    ? EmptyState(icon: Icons.event_repeat_outlined, message: l10n.upkeepSelectHint)
                    : UpkeepDetailScreen(
                        key: ValueKey(selected),
                        taskId: selected,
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
