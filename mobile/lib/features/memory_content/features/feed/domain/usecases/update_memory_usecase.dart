import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../entities/memory_content.dart';
import '../repositories/file_storage_repository.dart';
import '../repositories/memory_repository.dart';

@lazySingleton
class UpdateMemoryUseCase {
  final FileStorageRepository _fileStorage;
  final MemoryRepository _repository;

  UpdateMemoryUseCase(this._fileStorage, this._repository);

  Future<MemoryContent> call(
    String id, {
    required String patientId,
    File? newFile,
    bool removeExistingFile = false,
    String? title,
    String? description,
    String? relationship,
    bool? isActive,
  }) async {
    String? fileUrlToSend;
    String? uploadedFileUrl;

    if (newFile != null) {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = newFile.path.split('.').last;
      final fileName = '${patientId}_$timestamp.$extension';

      uploadedFileUrl = await _fileStorage.uploadFile(
        file: newFile,
        fileName: fileName,
        folderPath: 'memories/photos',
      );
      fileUrlToSend = uploadedFileUrl;
    } else if (removeExistingFile) {
      fileUrlToSend = '';
    }

    try {
      return await _repository.updateMemory(
        id,
        title: title,
        description: description,
        fileUrl: fileUrlToSend,
        relationship: relationship,
        isActive: isActive,
      );
    } catch (e) {
      if (uploadedFileUrl != null && uploadedFileUrl.isNotEmpty) {
        try {
          await _fileStorage.deleteFile(uploadedFileUrl);
        } catch (deleteError) {
          debugPrint(
            'Rollback sırasında Firebase Storage dosyası silinemedi ($uploadedFileUrl): $deleteError',
          );
        }
      }
      rethrow;
    }
  }
}
