// Confirmation dialog that names the entry being deleted; resolves to true only when the user confirms.

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

Future<bool> confirmDelete(BuildContext context, String name) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.deleteConfirmTitle(name)),
      content: Text(l10n.deleteConfirmBody),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.actionCancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.actionDelete)),
      ],
    ),
  );
  return confirmed ?? false;
}
