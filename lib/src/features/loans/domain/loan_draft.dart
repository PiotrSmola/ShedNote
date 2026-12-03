// Values entered in the loan form for either direction, normalised before saving: a new loan (LoanDraft) or
// changes to an existing one (LoanEdit), where the item name can change only for borrowed things.

import '../../../core/database/loan_direction.dart';

class LoanDraft {
  LoanDraft.lentOut({
    required int this.itemId,
    required String person,
    required this.lentAt,
    this.dueAt,
    String note = '',
  }) : direction = LoanDirection.lentOut,
       itemName = '',
       person = person.trim(),
       note = note.trim();

  LoanDraft.borrowed({
    required String itemName,
    required String owner,
    required this.lentAt,
    this.dueAt,
    String note = '',
  }) : direction = LoanDirection.borrowed,
       itemId = null,
       itemName = itemName.trim(),
       person = owner.trim(),
       note = note.trim();

  final LoanDirection direction;
  final int? itemId;
  final String itemName;
  final String person;
  final DateTime lentAt;
  final DateTime? dueAt;
  final String note;

  bool get isValid {
    final due = dueAt;
    final hasSubject = direction == LoanDirection.lentOut ? itemId != null : itemName.isNotEmpty;
    return hasSubject && person.isNotEmpty && (due == null || !due.isBefore(lentAt));
  }
}

class LoanEdit {
  LoanEdit({required String person, required this.lentAt, this.dueAt, String note = '', String? itemName})
    : person = person.trim(),
      note = note.trim(),
      itemName = itemName?.trim();

  final String person;
  final DateTime lentAt;
  final DateTime? dueAt;
  final String note;
  final String? itemName;

  bool get isValid {
    final due = dueAt;
    final name = itemName;
    return person.isNotEmpty && (name == null || name.isNotEmpty) && (due == null || !due.isBefore(lentAt));
  }
}
