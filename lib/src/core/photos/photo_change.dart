// What a form wants to do with a record's photo on save: keep it, replace it with a picked file, or remove it.

sealed class PhotoChange {
  const PhotoChange();
}

final class KeepPhoto extends PhotoChange {
  const KeepPhoto();
}

final class ReplacePhoto extends PhotoChange {
  const ReplacePhoto(this.sourcePath);

  final String sourcePath;
}

final class RemovePhoto extends PhotoChange {
  const RemovePhoto();
}
