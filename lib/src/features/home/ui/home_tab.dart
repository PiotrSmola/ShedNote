// Start tab: today's date, entry counts, a backup reminder, loans and upkeep that need attention, quick
// actions (add an item, lend, note a borrowed item, add upkeep), recently added items and five pro tips. On
// wide screens the content is split into two columns.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/time/dates.dart';
import '../../../core/time/today.dart';
import '../../../core/widgets/festive_decorations.dart';
import '../../backup/application/backup_status.dart';
import '../../backup/ui/backup_actions.dart';
import '../../items/domain/item_overview.dart';
import '../../items/ui/item_detail_screen.dart';
import '../../items/ui/item_form_screen.dart';
import '../../items/ui/widgets/item_tile.dart';
import '../../loans/ui/loan_detail_screen.dart';
import '../../loans/ui/loan_form_screen.dart';
import '../../loans/ui/widgets/loan_tile.dart';
import '../../upkeep/ui/upkeep_detail_screen.dart';
import '../../upkeep/ui/upkeep_tab.dart';
import '../../upkeep/ui/widgets/upkeep_tile.dart';
import '../application/home_providers.dart';
import '../domain/attention_entry.dart';
import '../domain/home_summary.dart';
import 'widgets/pro_tip_text.dart';

enum HomeDestination { items, loans, upkeep, circuits }

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key, required this.onOpen});

  final ValueChanged<HomeDestination> onOpen;

  static const double _twoColumnWidth = 840;
  static const double _maxContentWidth = 1200;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final counts = ref.watch(homeCountsProvider).value;

    final overview = <Widget>[
      if (counts != null && counts.isEmpty) _WelcomeCard(onOpen: onOpen),
      if (counts != null && !counts.isEmpty) _CountGrid(counts: counts, onOpen: onOpen),
      if (counts != null && !counts.isEmpty && ref.watch(backupDueProvider)) const BackupReminderCard(),
      _Section(title: l10n.homeAttention, child: const _AttentionList()),
      _Section(title: l10n.homeQuickActions, child: const _QuickActions()),
    ];
    final more = <Widget>[
      _RecentItems(onShowAll: () => onOpen(HomeDestination.items)),
      _Section(title: l10n.homeTips, subtitle: l10n.homeTipsSubtitle, child: const _ProTips()),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _twoColumnWidth;
        final dateLine = Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        formatLongDate(today, l10n.localeName),
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ),
                  const FestiveSprig(),
                ],
              ),
              const FestiveGarland(),
            ],
          ),
        );
        Widget column(List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final child in children)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: child,
              ),
          ],
        );
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xl),
              children: [
                dateLine,
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: column(overview)),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(child: column(more)),
                    ],
                  )
                else
                  column([...overview, ...more]),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Semantics(header: true, child: Text(title, style: theme.textTheme.titleLarge)),
            ),
            ?trailing,
          ],
        ),
        if (subtitle != null) Text(subtitle!, style: theme.textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.onOpen});

  final ValueChanged<HomeDestination> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget row(IconData icon, String text, HomeDestination destination) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(text, style: theme.textTheme.bodyLarge),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => onOpen(destination),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.homeWelcomeTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.homeWelcomeBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            row(Icons.inventory_2_outlined, l10n.homeWelcomeItems, HomeDestination.items),
            row(Icons.swap_horiz, l10n.homeWelcomeLoans, HomeDestination.loans),
            row(Icons.event_repeat_outlined, l10n.homeWelcomeUpkeep, HomeDestination.upkeep),
            row(Icons.electrical_services_outlined, l10n.homeWelcomeCircuits, HomeDestination.circuits),
          ],
        ),
      ),
    );
  }
}

class _CountGrid extends StatelessWidget {
  const _CountGrid({required this.counts, required this.onOpen});

  final HomeCounts counts;
  final ValueChanged<HomeDestination> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tiles = [
      _CountTile(
        icon: Icons.inventory_2_outlined,
        value: counts.items,
        label: l10n.homeCountItems,
        onTap: () => onOpen(HomeDestination.items),
      ),
      _CountTile(
        icon: Icons.north_east,
        value: counts.lentOut,
        label: l10n.homeCountLentOut,
        onTap: () => onOpen(HomeDestination.loans),
      ),
      _CountTile(
        icon: Icons.south_west,
        value: counts.borrowed,
        label: l10n.homeCountBorrowed,
        onTap: () => onOpen(HomeDestination.loans),
      ),
      _CountTile(
        icon: Icons.event_repeat_outlined,
        value: counts.upkeepSoon,
        label: l10n.homeCountUpkeep,
        onTap: () => onOpen(HomeDestination.upkeep),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final columns = (constraints.maxWidth / (AppSpacing.countTileMinWidth * scale)).floor().clamp(1, 4);
        final width = (constraints.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: width,
                child: tile.copyWith(compact: columns == 1),
              ),
          ],
        );
      },
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final int value;
  final String label;
  final VoidCallback onTap;
  final bool compact;

  _CountTile copyWith({required bool compact}) =>
      _CountTile(icon: icon, value: value, label: label, onTap: onTap, compact: compact);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          button: true,
          label: context.l10n.homeCountSemantics(label, value),
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: compact
                ? Row(
                    children: [
                      Icon(icon, color: theme.colorScheme.primary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
                      Text('$value', style: theme.textTheme.titleLarge),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: theme.colorScheme.primary),
                      const SizedBox(height: AppSpacing.sm),
                      Text('$value', style: theme.textTheme.headlineMedium),
                      Text(label, style: theme.textTheme.bodyMedium),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _AttentionList extends ConsumerWidget {
  const _AttentionList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loans = ref.watch(attentionLoansProvider).value ?? const <Loan>[];
    final upkeep = ref.watch(attentionUpkeepProvider).value ?? const <UpkeepTask>[];
    final entries = attentionEntries(loans, upkeep);
    if (entries.isEmpty) {
      return Card(
        child: ListTile(
          leading: Icon(Icons.check_circle_outline, color: Theme.of(context).colorScheme.secondary),
          title: Text(l10n.homeAttentionEmpty, style: Theme.of(context).textTheme.bodyLarge),
        ),
      );
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, entry) in entries.indexed) ...[
            if (index > 0) const Divider(),
            switch (entry) {
              AttentionLoan(:final loan) => LoanTile(
                loan: loan,
                onTap: () => Navigator.of(context).push(LoanDetailScreen.route(loan.id)),
              ),
              AttentionUpkeep(:final task) => UpkeepTile(
                task: task,
                onTap: () => Navigator.of(context).push(UpkeepDetailScreen.route(task.id)),
              ),
            },
          ],
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        FilledButton.icon(
          onPressed: () => navigator.push(ItemFormScreen.route()),
          icon: const Icon(Icons.add),
          label: Text(l10n.actionAddItem),
        ),
        OutlinedButton.icon(
          onPressed: () => navigator.push(LoanFormScreen.route(direction: LoanDirection.lentOut)),
          icon: const Icon(Icons.north_east),
          label: Text(l10n.actionLendItem),
        ),
        OutlinedButton.icon(
          onPressed: () => navigator.push(LoanFormScreen.route(direction: LoanDirection.borrowed)),
          icon: const Icon(Icons.south_west),
          label: Text(l10n.actionNoteBorrowed),
        ),
        OutlinedButton.icon(
          onPressed: () => addUpkeep(context),
          icon: const Icon(Icons.event_repeat_outlined),
          label: Text(l10n.actionAddUpkeep),
        ),
      ],
    );
  }
}

class _RecentItems extends ConsumerWidget {
  const _RecentItems({required this.onShowAll});

  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = ref.watch(recentItemsProvider).value ?? const <ItemOverview>[];
    if (items.isEmpty) return const SizedBox.shrink();
    return _Section(
      title: l10n.homeRecentItems,
      trailing: TextButton(onPressed: onShowAll, child: Text(l10n.homeShowAll)),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (index, overview) in items.indexed) ...[
              if (index > 0) const Divider(),
              ItemTile(
                overview: overview,
                onTap: () => Navigator.of(context).push(ItemDetailScreen.route(overview.item.id)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProTips extends ConsumerWidget {
  const _ProTips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tips = ref.watch(proTipsProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Column(
          children: [
            for (final (index, tip) in tips.indexed) ...[
              if (index > 0) const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline, color: theme.colorScheme.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(proTipText(l10n, tip), style: theme.textTheme.bodyLarge)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
