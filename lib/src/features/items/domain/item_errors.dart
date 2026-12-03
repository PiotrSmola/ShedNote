// Errors raised by item use cases that the UI turns into user-facing messages.

class ItemHasActiveLoanException implements Exception {
  const ItemHasActiveLoanException(this.itemId);

  final int itemId;
}
