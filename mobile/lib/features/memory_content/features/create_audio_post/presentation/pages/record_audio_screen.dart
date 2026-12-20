import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../../core/di/injection.dart';
import '../../../../../../core/widgets/app_snack_bar.dart';
import '../../../create_text_post/presentation/widgets/permission_denied_dialog.dart';
import '../../../feed/presentation/bloc/memory_bloc.dart';
import '../../../feed/presentation/bloc/memory_state.dart';
import '../cubit/record_audio_cubit.dart';
import '../cubit/record_audio_state.dart';
import '../utils/record_audio_submitter.dart';
import '../widgets/record_audio_capture_section.dart';
import '../widgets/record_audio_preview_section.dart';
import '../widgets/record_audio_submit_action.dart';

class RecordAudioScreen extends StatelessWidget {
  final String? patientId;

  const RecordAudioScreen({super.key, this.patientId});

  @override
  Widget build(BuildContext context) {
    bool hasMemoryBloc = false;
    try {
      context.read<MemoryBloc>();
      hasMemoryBloc = true;
    } catch (_) {}

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<RecordAudioCubit>()),
        if (!hasMemoryBloc) BlocProvider(create: (_) => getIt<MemoryBloc>()),
      ],
      child: _RecordAudioView(patientId: patientId),
    );
  }
}

class _RecordAudioView extends StatefulWidget {
  final String? patientId;

  const _RecordAudioView({this.patientId});

  @override
  State<_RecordAudioView> createState() => _RecordAudioViewState();
}

class _RecordAudioViewState extends State<_RecordAudioView>
    with WidgetsBindingObserver {
  bool _isStopping = false;
  bool _isPreparingSubmit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused &&
        state != AppLifecycleState.hidden) {
      return;
    }

    final cubit = context.read<RecordAudioCubit>();
    if (_isStopping ||
        cubit.isClosed ||
        cubit.state.step != RecordStep.recording) {
      return;
    }

    _isStopping = true;
    cubit.stopRecording().whenComplete(() {
      _isStopping = false;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _submitAudio(BuildContext context, String audioPath) async {
    if (_isPreparingSubmit) return;

    // Paylaşım/yükleme başlarken önizleme sesi çalıyorsa anında duraklat.
    await context.read<RecordAudioCubit>().pausePreview();
    if (!context.mounted) return;

    await RecordAudioSubmitter.submit(
      context: context,
      audioPath: audioPath,
      explicitPatientId: widget.patientId,
      onPreparingChanged: (isPreparing) {
        if (mounted) setState(() => _isPreparingSubmit = isPreparing);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MemoryBloc, MemoryState>(
      listener: (context, memoryState) {
        if (memoryState is MemoryOperationSuccess) {
          // Başarıyla yüklenen geçici .m4a kayıt dosyasını diskten temizle.
          unawaited(context.read<RecordAudioCubit>().cleanupUploadedFile());
          AppSnackBar.showSuccess(context, memoryState.message);
          context.pop(true);
        } else if (memoryState is MemoryError) {
          AppSnackBar.showError(context, memoryState.message);
        }
      },
      child: BlocConsumer<RecordAudioCubit, RecordAudioState>(
        listenWhen: (prev, current) =>
            prev.step != current.step ||
            prev.permissionDenied != current.permissionDenied,
        listener: (context, state) {
          if (state.step == RecordStep.failure && state.errorMessage != null) {
            AppSnackBar.showError(context, state.errorMessage!);
          }
          if (state.permissionDenied) {
            showDialog<void>(
              context: context,
              builder: (_) => PermissionDeniedDialog(
                onOpenSettings: () =>
                    context.read<RecordAudioCubit>().openAppSettings(),
              ),
            );
          }
        },
        builder: (context, state) {
          final isReview = state.step == RecordStep.review;
          final memoryState = context.watch<MemoryBloc>().state;
          final isSubmitting =
              _isPreparingSubmit ||
              memoryState is MemoryLoading ||
              (memoryState is MemoryLoaded && memoryState.isActionInProgress);

          final cubit = context.read<RecordAudioCubit>();

          return PopScope(
            canPop: !isSubmitting,
            onPopInvokedWithResult: (didPop, result) async {
              if (!didPop || result == true) return;
              if (cubit.state.step == RecordStep.recording ||
                  cubit.state.step == RecordStep.paused ||
                  cubit.state.step == RecordStep.review) {
                await cubit.discardRecording();
              }
            },
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  icon: const BackButtonIcon(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(context).maybePop(),
                ),
                title: const Text('Ses Kaydı'),
                actions: [
                  if (isReview)
                    RecordAudioSubmitAction(
                      isSubmitting: isSubmitting,
                      canSubmit: state.audioPath != null && !isSubmitting,
                      onSubmit: () => _submitAudio(context, state.audioPath!),
                    ),
                ],
              ),
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      const Spacer(),
                      if (!isReview)
                        RecordAudioCaptureSection(
                          step: state.step,
                          recordDuration: state.recordDuration,
                          onStartRecording: cubit.startRecording,
                          onPauseRecording: cubit.pauseRecording,
                          onResumeRecording: cubit.resumeRecording,
                          onStopRecording: cubit.stopRecording,
                        )
                      else
                        RecordAudioPreviewSection(
                          state: state,
                          isSubmitting: isSubmitting,
                        ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
