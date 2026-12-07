import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/theme_cubit.dart';

/// Upload-oriented image processing presets for picking and cropping.
enum MediaImagePreset {
  /// Square 1:1 profile avatar capped at 600x600 JPEG.
  avatar(
    maxDimension: 600,
    compressQuality: 82,
    lockSquareAspectRatio: true,
    circularCropOverlay: true,
    preferredCameraDevice: CameraDevice.front,
    toolbarTitle: 'Profil Fotoğrafını Kırp',
  ),

  /// Memory feed photo capped at 1600px on the longest edge as JPEG.
  memoryPhoto(
    maxDimension: 1600,
    compressQuality: 80,
    lockSquareAspectRatio: false,
    circularCropOverlay: false,
    preferredCameraDevice: CameraDevice.rear,
    toolbarTitle: 'Fotoğrafı Kırp',
  );

  final int maxDimension;
  final int compressQuality;
  final bool lockSquareAspectRatio;
  final bool circularCropOverlay;
  final CameraDevice preferredCameraDevice;
  final String toolbarTitle;

  const MediaImagePreset({
    required this.maxDimension,
    required this.compressQuality,
    required this.lockSquareAspectRatio,
    required this.circularCropOverlay,
    required this.preferredCameraDevice,
    required this.toolbarTitle,
  });
}

abstract class MediaService {
  Future<File?> pickAndCropImage({
    ImageSource source = ImageSource.gallery,
    MediaImagePreset preset = MediaImagePreset.memoryPhoto,
  });
}

@LazySingleton(as: MediaService)
class MediaServiceImpl implements MediaService {
  final ImagePicker _picker;
  final ImageCropper _cropper;
  final ThemeCubit _themeCubit;

  MediaServiceImpl(this._picker, this._cropper, this._themeCubit);

  ThemeData _resolveActiveTheme() {
    final mode = _themeCubit.state;
    final isDark = switch (mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    return isDark ? AppTheme.darkTheme : AppTheme.lightTheme;
  }

  @override
  Future<File?> pickAndCropImage({
    ImageSource source = ImageSource.gallery,
    MediaImagePreset preset = MediaImagePreset.memoryPhoto,
  }) async {
    // Pick full source resolution so cropping does not downscale twice or
    // degrade detail when the user crops into a smaller region.
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      preferredCameraDevice: preset.preferredCameraDevice,
      requestFullMetadata: false,
    );

    if (pickedFile == null) return null;

    CroppedFile? croppedFile;
    try {
      final aspectRatioPresets = preset.lockSquareAspectRatio
          ? const <CropAspectRatioPresetData>[CropAspectRatioPreset.square]
          : const <CropAspectRatioPresetData>[
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.ratio16x9,
            ];

      final activeTheme = _resolveActiveTheme();
      final isDark = activeTheme.brightness == Brightness.dark;
      final colorScheme = activeTheme.colorScheme;

      croppedFile = await _cropper.cropImage(
        sourcePath: pickedFile.path,
        maxWidth: preset.maxDimension,
        maxHeight: preset.maxDimension,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: preset.compressQuality,
        aspectRatio: preset.lockSquareAspectRatio
            ? const CropAspectRatio(ratioX: 1, ratioY: 1)
            : null,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: preset.toolbarTitle,
            toolbarColor: isDark ? colorScheme.surface : colorScheme.primary,
            toolbarWidgetColor: isDark
                ? colorScheme.onSurface
                : colorScheme.onPrimary,
            backgroundColor: activeTheme.scaffoldBackgroundColor,
            activeControlsWidgetColor: colorScheme.primary,
            cropStyle: preset.circularCropOverlay
                ? CropStyle.circle
                : CropStyle.rectangle,
            initAspectRatio: preset.lockSquareAspectRatio
                ? CropAspectRatioPreset.square
                : CropAspectRatioPreset.original,
            lockAspectRatio: preset.lockSquareAspectRatio,
            aspectRatioPresets: aspectRatioPresets,
          ),
          IOSUiSettings(
            title: preset.toolbarTitle,
            doneButtonTitle: 'Bitti',
            cancelButtonTitle: 'İptal',
            cropStyle: preset.circularCropOverlay
                ? CropStyle.circle
                : CropStyle.rectangle,
            aspectRatioLockEnabled: preset.lockSquareAspectRatio,
            resetAspectRatioEnabled: !preset.lockSquareAspectRatio,
            aspectRatioPickerButtonHidden: preset.lockSquareAspectRatio,
            aspectRatioPresets: aspectRatioPresets,
          ),
        ],
      );

      if (croppedFile != null) {
        return File(croppedFile.path);
      }

      return null;
    } finally {
      if (croppedFile == null || croppedFile.path != pickedFile.path) {
        try {
          final tempFile = File(pickedFile.path);
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {
          // Best-effort cleanup of temporary picker file.
        }
      }
    }
  }
}
