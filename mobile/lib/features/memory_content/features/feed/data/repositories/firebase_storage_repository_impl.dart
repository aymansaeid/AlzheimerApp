import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';

import '../../domain/repositories/file_storage_repository.dart';

@LazySingleton(as: FileStorageRepository)
class FirebaseStorageRepositoryImpl implements FileStorageRepository {
  final FirebaseStorage _firebaseStorage;

  FirebaseStorageRepositoryImpl(this._firebaseStorage);

  @override
  Future<String> uploadFile({
    required File file,
    required String fileName,
    required String folderPath,
  }) async {
    try {
      final ref = _firebaseStorage.ref().child('$folderPath/$fileName');

      String? mimeType;
      final ext = fileName.split('.').last.toLowerCase();
      if (ext == 'jpg' || ext == 'jpeg') {
        mimeType = 'image/jpeg';
      } else if (ext == 'png') {
        mimeType = 'image/png';
      } else if (ext == 'webp') {
        mimeType = 'image/webp';
      } else if (ext == 'm4a') {
        mimeType = 'audio/m4a';
      } else if (ext == 'mp3') {
        mimeType = 'audio/mp3';
      } else if (ext == 'aac') {
        mimeType = 'audio/aac';
      }

      final metadata = SettableMetadata(
        contentType: mimeType,
        cacheControl: 'public, max-age=31536000',
      );

      final uploadTask = await ref.putFile(file, metadata);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      return downloadUrl;
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'FirebaseStorageRepositoryImpl.uploadFile',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> deleteFile(String fileUrl) async {
    if (fileUrl.isEmpty) return;
    try {
      final ref = _firebaseStorage.refFromURL(fileUrl);
      await ref.delete();
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'FirebaseStorageRepositoryImpl.deleteFile',
        stackTrace: stack,
      );
    }
  }
}
