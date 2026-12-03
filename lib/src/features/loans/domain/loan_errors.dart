// Errors raised by loan use cases that the UI turns into user-facing messages.

class ItemAlreadyLentException implements Exception {
  const ItemAlreadyLentException(this.itemId);

  final int itemId;
}

class ItemNotFoundException implements Exception {
  const ItemNotFoundException(this.itemId);

  final int itemId;
}
