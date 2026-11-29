import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';

abstract class MediaService {
  Future<File?> pickAndCropImage({
    ImageSource source = ImageSource.gallery,
    double maxWidth = 1080,
    double maxHeight = 1080,
    int imageQuality = 85,
  });
}

@LazySingleton(as: MediaService)
class MediaServiceImpl implements MediaService {
  final ImagePicker _picker;
  final ImageCropper _cropper;

  MediaServiceImpl(this._picker, this._cropper);

  @override
  Future<File?> pickAndCropImage({
    ImageSource source = ImageSource.gallery,
    double maxWidth = 1080,
    double maxHeight = 1080,
    int imageQuality = 85,
  }) async {
    // 1. Kamera veya galeriden görsel seçimi
    // Kamera seçildiğinde native kamera overlay olarak açılır ve çekim sonrası
    // native önizleme (İptal / Fotoğrafı Kullan) ekranı gösterilir.
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
      preferredCameraDevice: CameraDevice.front,
    );

    if (pickedFile == null) return null;

    // 2. Seçilen görseli hemen kırpma penceresine yönlendirme
    final CroppedFile? croppedFile = await _cropper.cropImage(
      sourcePath: pickedFile.path,
      maxWidth: maxWidth.toInt(),
      maxHeight: maxHeight.toInt(),
      compressQuality: imageQuality,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Fotoğrafı Kırp',
          toolbarColor: Colors.deepPurple,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio4x3,
            CropAspectRatioPreset.ratio16x9,
          ],
        ),
        IOSUiSettings(
          title: 'Fotoğrafı Kırp',
          aspectRatioLockEnabled: false,
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio4x3,
            CropAspectRatioPreset.ratio16x9,
          ],
        ),
      ],
    );

    if (croppedFile != null) {
      return File(croppedFile.path);
    }

    return null;
  }
}
