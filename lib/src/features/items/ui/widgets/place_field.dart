// Home place field of the item form: suggests places already used for other items.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/suggestion_field.dart';
import '../../application/items_providers.dart';

class PlaceField extends ConsumerWidget {
  const PlaceField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SuggestionField(
      controller: controller,
      suggestions: ref.watch(placesProvider).value ?? const [],
      label: l10n.itemPlaceLabel,
      hint: l10n.itemPlaceHint,
      validator: (value) => (value ?? '').trim().isEmpty ? l10n.itemPlaceRequired : null,
    );
  }
}
