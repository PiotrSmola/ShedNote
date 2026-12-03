// Icon field of the item form and the bottom sheet that lets the user pick one of the grouped symbols
// (or none). Each symbol has a localised name for tooltips and screen readers.

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/item_symbol.dart';
import 'item_symbols.dart';

class ItemSymbolField extends StatelessWidget {
  const ItemSymbolField({super.key, required this.symbol, required this.onChanged});

  final ItemSymbol? symbol;
  final ValueChanged<ItemSymbol?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final result = await showModalBottomSheet<_Choice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _SymbolSheet(selected: symbol),
    );
    if (result != null) onChanged(result.symbol);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final current = symbol;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.itemIconLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: () => _pick(context),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          ),
          child: Row(
            children: [
              Icon(iconForSymbol(current), color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(current == null ? l10n.itemIconNone : symbolLabel(l10n, current))),
              Text(
                l10n.itemIconPick,
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.itemIconHint, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

class _Choice {
  const _Choice(this.symbol);

  final ItemSymbol? symbol;
}

class _SymbolSheet extends StatelessWidget {
  const _SymbolSheet({required this.selected});

  final ItemSymbol? selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.lg),
        children: [
          Text(l10n.itemIconPick, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: ChoiceChip(
              label: Text(l10n.itemIconNone),
              selected: selected == null,
              onSelected: (_) => Navigator.of(context).pop(const _Choice(null)),
            ),
          ),
          for (final group in ItemSymbolGroup.values) ...[
            const SizedBox(height: AppSpacing.md),
            Text(symbolGroupLabel(l10n, group), style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final symbol in ItemSymbol.values.where((s) => s.group == group))
                  _SymbolButton(
                    symbol: symbol,
                    selected: symbol == selected,
                    onTap: () => Navigator.of(context).pop(_Choice(symbol)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SymbolButton extends StatelessWidget {
  const _SymbolButton({required this.symbol, required this.selected, required this.onTap});

  final ItemSymbol symbol;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = symbolLabel(context.l10n, symbol);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            onTap: onTap,
            child: SizedBox.square(
              dimension: AppSpacing.touchTarget + AppSpacing.sm,
              child: Icon(iconForSymbol(symbol), color: selected ? colors.primary : colors.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}
