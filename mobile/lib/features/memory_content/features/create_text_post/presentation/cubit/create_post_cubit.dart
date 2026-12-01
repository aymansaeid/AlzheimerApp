import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';

import '../../../../../../core/services/media_service.dart';
import '../../../../../../core/services/permission_service.dart';
import '../../../feed/domain/entities/memory_content.dart';
import 'create_post_state.dart';

@injectable
class CreatePostCubit extends Cubit<CreatePostState> {
  final PermissionService _permissionService;
  final MediaService _mediaService;

  CreatePostCubit(
    this._permissionService,
    this._mediaService,
  ) : super(const CreatePostState());

  void initForEdit(MemoryContent memory) {
    final trimmedUrl = memory.fileUrl.trim();
    emit(
      state.copyWith(
        title: memory.title ?? '',
        content: memory.description ?? '',
        existingImageUrl: () => trimmedUrl.isNotEmpty ? trimmedUrl : null,
      ),
    );
  }

  void onTitleChanged(String title) {
    emit(state.copyWith(title: title));
  }

  void onContentChanged(String content) {
    emit(state.copyWith(content: content));
  }

  Future<void> pickImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    // Zaten seçim yapılıyorsa tıklamayı yok say
    if (state.isPickingImage) return;

    emit(
      state.copyWith(
        isPickingImage: true,
        permissionDenied: false,
        deniedPermissionSource: () => null,
      ),
    );

    try {
      // 1. İzin kontrolü
      final hasPermission = source == ImageSource.camera
          ? await _permissionService.requestCameraPermission()
          : await _permissionService.requestGalleryPermission();
      if (isClosed) return;
      if (!hasPermission) {
        emit(
          state.copyWith(
            permissionDenied: true,
            deniedPermissionSource: () => source,
            isPickingImage: false,
          ),
        );
        return;
      }

      // 2. Görsel seç ve kırp
      final File? croppedImage = await _mediaService.pickAndCropImage(
        source: source,
        preset: MediaImagePreset.memoryPhoto,
      );
      if (isClosed) return;
      if (croppedImage != null) {
        emit(
          state.copyWith(
            selectedImage: () => croppedImage,
            existingImageUrl: () => null,
            isPickingImage: false,
          ),
        );
      } else {
        emit(state.copyWith(isPickingImage: false));
      }
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(isPickingImage: false));
      }
    }
  }

  void removeImage() {
    emit(
      state.copyWith(
        selectedImage: () => null,
        existingImageUrl: () => null,
      ),
    );
  }

  Future<void> openAppSettings() async {
    await _permissionService.openSettings();
  }
}
