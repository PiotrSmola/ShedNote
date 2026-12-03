// Text field for an item's home place that suggests places already used, while still accepting new text.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/field_limits.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/search/fold_for_search.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/items_providers.dart';

class PlaceField extends ConsumerStatefulWidget {
  const PlaceField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  ConsumerState<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends ConsumerState<PlaceField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Iterable<String> _suggestions(List<String> places, String text) {
    final query = foldForSearch(text);
    if (query.isEmpty) return places;
    return places.where((place) {
      final folded = foldForSearch(place);
      return folded.contains(query) && folded != query;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final places = ref.watch(placesProvider).value ?? const <String>[];
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsBuilder: (value) => _suggestions(places, value.text),
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) => TextFormField(
        controller: textController,
        focusNode: focusNode,
        textCapitalization: TextCapitalization.sentences,
        maxLength: FieldLimits.shortText,
        decoration: InputDecoration(
          labelText: l10n.itemPlaceLabel,
          hintText: l10n.itemPlaceHint,
          counterText: '',
        ),
        validator: (value) => (value ?? '').trim().isEmpty ? l10n.itemPlaceRequired : null,
        onFieldSubmitted: (_) => onSubmitted(),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: AppSpacing.xs,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: AppSpacing.detailPhotoHeight),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final option in options) ListTile(title: Text(option), onTap: () => onSelected(option)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
