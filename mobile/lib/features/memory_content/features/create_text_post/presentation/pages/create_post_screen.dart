import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../../core/di/injection.dart';
import '../../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../../core/widgets/profile_picture_options_sheet.dart';
import '../../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../../auth/presentation/bloc/auth_state.dart'
    show AuthAuthenticated;
import '../../../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../feed/domain/entities/memory_content.dart';
import '../../../feed/presentation/bloc/memory_bloc.dart';
import '../../../feed/presentation/bloc/memory_event.dart';
import '../../../feed/presentation/bloc/memory_state.dart';
import '../../../feed/presentation/utils/relationship_resolver.dart';
import '../cubit/create_post_cubit.dart';
import '../cubit/create_post_state.dart';
import '../widgets/permission_denied_dialog.dart';
import '../widgets/post_image_picker_section.dart';

class CreatePostScreen extends StatelessWidget {
  final String? patientId;
  final MemoryContent? memoryToEdit;

  const CreatePostScreen({
    super.key,
    this.patientId,
    this.memoryToEdit,
  });

  @override
  Widget build(BuildContext context) {
    bool hasMemoryBloc = false;
    try {
      context.read<MemoryBloc>();
      hasMemoryBloc = true;
    } catch (_) {}

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final cubit = getIt<CreatePostCubit>();
            if (memoryToEdit != null) {
              cubit.initForEdit(memoryToEdit!);
            }
            return cubit;
          },
        ),
        if (!hasMemoryBloc) BlocProvider(create: (_) => getIt<MemoryBloc>()),
      ],
      child: _CreatePostView(
        patientId: patientId,
        memoryToEdit: memoryToEdit,
      ),
    );
  }
}

class _CreatePostView extends StatefulWidget {
  final String? patientId;
  final MemoryContent? memoryToEdit;

  const _CreatePostView({
    this.patientId,
    this.memoryToEdit,
  });

  @override
  State<_CreatePostView> createState() => _CreatePostViewState();
}

class _CreatePostViewState extends State<_CreatePostView> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  bool _isPreparingSubmit = false;

  bool get _isEditMode => widget.memoryToEdit != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.memoryToEdit?.title ?? '',
    );
    _contentController = TextEditingController(
      text: widget.memoryToEdit?.description ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _onPickImageTap(BuildContext context) async {
    final action = await showProfilePictureOptionsSheet(
      context,
      hasPhoto: false,
      title: 'Fotoğraf Ekle',
    );
    if (action == null || !context.mounted) return;

    final cubit = context.read<CreatePostCubit>();
    switch (action) {
      case ProfilePictureAction.view:
        break;
      case ProfilePictureAction.camera:
        await cubit.pickImage(source: ImageSource.camera);
        break;
      case ProfilePictureAction.gallery:
        await cubit.pickImage(source: ImageSource.gallery);
        break;
      case ProfilePictureAction.remove:
        break;
    }
  }

  Future<void> _submitPost(
    BuildContext context,
    CreatePostState postState,
  ) async {
    if (!postState.isValid || postState.isPickingImage || _isPreparingSubmit) {
      return;
    }

    // 1. Patient ID Çözümleme
    String targetPatientId = widget.patientId ?? '';
    if (targetPatientId.isEmpty) {
      final memoryState = context.read<MemoryBloc>().state;
      if (memoryState is MemoryLoaded && memoryState.patientId.isNotEmpty) {
        targetPatientId = memoryState.patientId;
      }
    }
    if (targetPatientId.isEmpty) {
      try {
        final dashboardState = context.read<DashboardBloc>().state;
        if (dashboardState is DashboardLoaded) {
          targetPatientId = dashboardState.summary.patientId;
        }
      } catch (_) {}
    }
    if (targetPatientId.isEmpty) {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        targetPatientId = authState.user.id;
      }
    }

    // 2. Uploader ID Çözümleme
    String uploaderId = '';
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      uploaderId = authState.user.id;
    }

    final trimmedTitle = _titleController.text.trim();
    final trimmedContent = _contentController.text.trim();

    if (_isEditMode) {
      final memory = widget.memoryToEdit!;
      final originalTitle = (memory.title ?? '').trim();
      final originalContent = (memory.description ?? '').trim();
      final hadOriginalImage = memory.fileUrl.trim().isNotEmpty;

      final String? titleToSend = trimmedTitle != originalTitle
          ? trimmedTitle
          : null;
      final String? descriptionToSend = trimmedContent != originalContent
          ? trimmedContent
          : null;
      final newFile = postState.selectedImage;
      final bool removeExistingFile =
          hadOriginalImage &&
          newFile == null &&
          (postState.existingImageUrl == null ||
              postState.existingImageUrl!.trim().isEmpty);

      if (titleToSend == null &&
          descriptionToSend == null &&
          newFile == null &&
          !removeExistingFile) {
        context.pop(false);
        return;
      }

      context.read<MemoryBloc>().add(
        UpdateMemory(
          memoryId: memory.id,
          patientId: memory.patientId.isNotEmpty
              ? memory.patientId
              : targetPatientId,
          newFile: newFile,
          removeExistingFile: removeExistingFile,
          title: titleToSend,
          description: descriptionToSend,
        ),
      );
      return;
    }

    // 3. Yakınlık Derecesi Çözümleme (bakım ekibindeki relationshipType)
    setState(() => _isPreparingSubmit = true);
    String relationship = 'Yakını';
    try {
      relationship = await resolveUploaderRelationship(
        context: context,
        patientId: targetPatientId,
        uploaderId: uploaderId,
      );
    } finally {
      if (mounted) {
        setState(() => _isPreparingSubmit = false);
      }
    }
    if (!context.mounted) return;

    // 4. MemoryBloc üzerinden gönderim:
    // Eğer postState.selectedImage null ise Firebase Storage'a yükleme yapılmaz,
    // doğrudan backend'e boş fileUrl ile kayıt gider.
    // Eğer resim varsa yalnızca görsel Firebase Storage'a gider, metinler backend'e gider.
    context.read<MemoryBloc>().add(
      CreateMemory(
        file: postState.selectedImage,
        patientId: targetPatientId,
        contentType: MemoryContentType.photo,
        title: trimmedTitle.isNotEmpty ? trimmedTitle : null,
        description: trimmedContent.isNotEmpty ? trimmedContent : null,
        relationship: relationship,
        uploaderId: uploaderId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MemoryBloc, MemoryState>(
      listener: (context, memoryState) {
        if (memoryState is MemoryOperationSuccess) {
          _titleController.clear();
          _contentController.clear();
          AppSnackBar.showSuccess(context, memoryState.message);
          context.pop(true); // Feed ekranına geri dön
        } else if (memoryState is MemoryError) {
          AppSnackBar.showError(context, memoryState.message);
        }
      },
      child: BlocConsumer<CreatePostCubit, CreatePostState>(
        listenWhen: (prev, current) =>
            prev.permissionDenied != current.permissionDenied,
        listener: (context, state) {
          // İzin reddedildiyse dialog aç
          if (state.permissionDenied) {
            final isCamera = state.deniedPermissionSource == ImageSource.camera;
            showDialog(
              context: context,
              builder: (_) => PermissionDeniedDialog(
                title: isCamera ? 'Kamera İzni Gerekli' : 'Galeri İzni Gerekli',
                message: isCamera
                    ? 'Fotoğraf çekebilmek için uygulamanın kamera erişim iznine ihtiyacı var. Ayarlardan izni açabilirsiniz.'
                    : 'Gönderinize fotoğraf ekleyebilmek için uygulamanın galeriye erişim iznine ihtiyacı var. Ayarlardan izni açabilirsiniz.',
                onOpenSettings: () =>
                    context.read<CreatePostCubit>().openAppSettings(),
              ),
            );
          }
        },
        builder: (context, state) {
          final memoryState = context.watch<MemoryBloc>().state;
          final isSubmitting =
              _isPreparingSubmit ||
              memoryState is MemoryLoading ||
              (memoryState is MemoryLoaded && memoryState.isActionInProgress);

          final isPickingImage = state.isPickingImage;
          final canSubmit =
              state.isValid && !isSubmitting && !isPickingImage;

          return PopScope(
            canPop: !isPickingImage,
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  icon: const BackButtonIcon(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: isPickingImage
                      ? null
                      : () => Navigator.of(context).maybePop(),
                ),
                title: Text(
                _isEditMode ? 'Gönderiyi Düzenle' : 'Yeni Gönderi',
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: isSubmitting
                      ? const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : TextButton(
                          onPressed: canSubmit
                              ? () => _submitPost(context, state)
                              : null,
                          child: Text(
                            _isEditMode ? 'Kaydet' : 'Paylaş',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: canSubmit
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant
                                            .withValues(alpha: 0.5),
                                ),
                          ),
                        ),
                ),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    enabled: !isSubmitting,
                    onChanged: (val) =>
                        context.read<CreatePostCubit>().onTitleChanged(val),
                    decoration: InputDecoration(
                      hintText: 'Başlık (Opsiyonel)',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintStyle: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color:
                                Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.6,
                                ),
                          ),
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _contentController,
                    enabled: !isSubmitting,
                    maxLines: null,
                    minLines: 4,
                    onChanged: (val) =>
                        context.read<CreatePostCubit>().onContentChanged(val),
                    decoration: const InputDecoration(
                      hintText: 'Neler düşünüyorsun?',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PostImagePickerSection(
                    selectedImage: state.selectedImage,
                    existingImageUrl: state.existingImageUrl,
                    isPickingImage: state.isPickingImage,
                    onPickImage: isSubmitting
                        ? () {}
                        : () => _onPickImageTap(context),
                    onRemoveImage: isSubmitting
                        ? () {}
                        : () => context.read<CreatePostCubit>().removeImage(),
                  ),
                ],
              ),
              ),
            ),
          );
        },
      ),
    );
  }
}
