import 'dart:typed_data';

enum StorageEnvironment {
  syntheticTest,
  syntheticPreview,
  production;

  bool get isSynthetic => this != StorageEnvironment.production;
}

typedef StorageIdentity = ({StorageEnvironment environment, String account});

enum StorageFailure {
  locked,
  missing,
  integrity,
  recovery,
  limit,
  lowSpace,
  invalidMedia,
  wrongAccount,
  wrongPassword,
  unavailable,
}

final class StorageException implements Exception {
  const StorageException(this.failure);

  final StorageFailure failure;

  @override
  String toString() => 'Private storage: ${failure.name}';
}

final class StoredMedia {
  const StoredMedia({
    required this.id,
    required this.sha256,
    required this.byteCount,
  });

  final String id;
  final String sha256;
  final int byteCount;
}

abstract interface class PrivateStorage {
  /// The caller must supply a currently authorized identity.
  Future<void> open(StorageIdentity identity);
  Future<void> close();
  Future<StoredMedia> saveOriginal(Uint8List bytes);
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes);
  Future<Uint8List> readMedia(String id);
}
