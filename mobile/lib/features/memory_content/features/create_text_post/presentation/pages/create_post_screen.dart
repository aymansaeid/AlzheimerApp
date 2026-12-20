import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../../core/di/injection.dart';
import '../../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../../core/widgets/profile_picture_options_sheet.dart';
import '../../../feed/domain/entities/memory_content.dart';
import '../../../feed/presentation/bloc/memory_bloc.dart';
import '../../../feed/presentation/bloc/memory_state.dart';
import '../cubit/create_post_cubit.dart';
import '../cubit/create_post_state.dart';
import '../utils/create_post_submitter.dart';
import '../widgets/create_post_form_body.dart';
import '../widgets/create_post_submit_action.dart';
import '../widgets/permission_denied_dialog.dart';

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

  const _CreatePostView({this.patientId, this.memoryToEdit});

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
      case ProfilePictureAction.camera:
        await cubit.pickImage(source: ImageSource.camera);
        break;
      case ProfilePictureAction.gallery:
        await cubit.pickImage(source: ImageSource.gallery);
        break;
      case ProfilePictureAction.view:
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

    await CreatePostSubmitter.submit(
      context: context,
      postState: postState,
      explicitPatientId: widget.patientId,
      memoryToEdit: widget.memoryToEdit,
      title: _titleController.text,
      content: _contentController.text,
      onPreparingChanged: (isPreparing) {
        if (mounted) setState(() => _isPreparingSubmit = isPreparing);
      },
    );
  }

  void _showPermissionDialog(BuildContext context, CreatePostState state) {
    final isCamera = state.deniedPermissionSource == ImageSource.camera;
    showDialog<void>(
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

  @override
  Widget build(BuildContext context) {
    return BlocListener<MemoryBloc, MemoryState>(
      listener: (context, memoryState) {
        if (memoryState is MemoryOperationSuccess) {
          _titleController.clear();
          _contentController.clear();
          AppSnackBar.showSuccess(context, memoryState.message);
          context.pop(true);
        } else if (memoryState is MemoryError) {
          AppSnackBar.showError(context, memoryState.message);
        }
      },
      child: BlocConsumer<CreatePostCubit, CreatePostState>(
        listenWhen: (prev, current) =>
            prev.permissionDenied != current.permissionDenied,
        listener: (context, state) {
          if (state.permissionDenied) {
            _showPermissionDialog(context, state);
          }
        },
        builder: (context, state) {
          final memoryState = context.watch<MemoryBloc>().state;
          final isSubmitting =
              _isPreparingSubmit ||
              memoryState is MemoryLoading ||
              (memoryState is MemoryLoaded && memoryState.isActionInProgress);

          final isPickingImage = state.isPickingImage;
          final isBusy = isSubmitting || isPickingImage;
          final canSubmit = state.isValid && !isBusy;

          return PopScope(
            canPop: !isBusy,
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  icon: const BackButtonIcon(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: isBusy
                      ? null
                      : () => Navigator.of(context).maybePop(),
                ),
                title: Text(
                  _isEditMode ? 'Gönderiyi Düzenle' : 'Yeni Gönderi',
                ),
                actions: [
                  CreatePostSubmitAction(
                    isSubmitting: isSubmitting,
                    canSubmit: canSubmit,
                    isEditMode: _isEditMode,
                    onSubmit: () => _submitPost(context, state),
                  ),
                ],
              ),
              body: CreatePostFormBody(
                titleController: _titleController,
                contentController: _contentController,
                state: state,
                isSubmitting: isSubmitting,
                onTitleChanged: (val) =>
                    context.read<CreatePostCubit>().onTitleChanged(val),
                onContentChanged: (val) =>
                    context.read<CreatePostCubit>().onContentChanged(val),
                onPickImage: () => _onPickImageTap(context),
                onRemoveImage: () =>
                    context.read<CreatePostCubit>().removeImage(),
              ),
            ),
          );
        },
      ),
    );
  }
}
