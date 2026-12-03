// Text form field that suggests previously used values (places, people) while accepting new text.
// Matching ignores case and diacritics.

import 'package:material_ui/material_ui.dart';

import '../database/field_limits.dart';
import '../search/fold_for_search.dart';
import '../theme/app_spacing.dart';

class SuggestionField extends StatefulWidget {
  const SuggestionField({
    super.key,
    required this.controller,
    required this.suggestions,
    required this.label,
    this.hint,
    this.validator,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final List<String> suggestions;
  final String label;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final bool autofocus;

  @override
  State<SuggestionField> createState() => _SuggestionFieldState();
}

class _SuggestionFieldState extends State<SuggestionField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Iterable<String> _matches(String text) {
    final query = foldForSearch(text);
    if (query.isEmpty) return widget.suggestions;
    return widget.suggestions.where((option) {
      final folded = foldForSearch(option);
      return folded.contains(query) && folded != query;
    });
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsBuilder: (value) => _matches(value.text),
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) => TextFormField(
        controller: textController,
        focusNode: focusNode,
        autofocus: widget.autofocus,
        maxLength: FieldLimits.shortText,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.label, hintText: widget.hint, counterText: ''),
        validator: widget.validator,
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
