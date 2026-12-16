import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../../core/services/app_audio_player_service.dart';
import '../../../../../../core/services/audio_record_service.dart';
import '../../../../../../core/services/permission_service.dart';
import 'record_audio_state.dart';

/// Ses kaydı oluşturma ve önizleme ekranının durum yöneticisi.
///
/// Önizleme oynatımı için kendi `AudioPlayer`'ını açmak yerine uygulama
/// genelindeki tek [AppAudioPlayerService] örneğini
/// [AppAudioPlayerService.recordPreviewId] kimliğiyle kullanır.
@injectable
class RecordAudioCubit extends Cubit<RecordAudioState> {
  final AudioRecordService _audioService;
  final AppAudioPlayerService _audioPlayerService;
  final PermissionService _permissionService;

  Timer? _timer;

  RecordAudioCubit(
    this._audioService,
    this._audioPlayerService,
    this._permissionService,
  ) : super(const RecordAudioState()) {
    _audioPlayerService.trackListenable.addListener(_onAudioTrackChanged);
    _audioPlayerService.positionListenable.addListener(_onAudioPositionChanged);
  }

  void _onAudioTrackChanged() {
    if (isClosed) return;
    final track = _audioPlayerService.currentTrack;

    // Yalnızca kayıt önizlemesi aktifken oynatma durumunu yansıt;
    // başka bir ses aktifse önizleme kesinlikle çalmıyor demektir.
    if (track.activeId != AppAudioPlayerService.recordPreviewId) {
      if (state.isPreviewPlaying) {
        emit(state.copyWith(isPreviewPlaying: false));
      }
      return;
    }

    final nextDuration = track.duration > Duration.zero
        ? track.duration
        : state.previewTotalDuration;
    emit(
      state.copyWith(
        isPreviewPlaying: track.isPlaying,
        previewTotalDuration: nextDuration,
        previewPosition: _audioPlayerService.currentPosition,
      ),
    );
  }

  void _onAudioPositionChanged() {
    if (isClosed) return;
    final track = _audioPlayerService.currentTrack;
    if (track.activeId != AppAudioPlayerService.recordPreviewId) return;

    final pos = _audioPlayerService.currentPosition;
    if (pos != state.previewPosition) {
      emit(state.copyWith(previewPosition: pos));
    }
  }

  Future<void> startRecording() async {
    final hasPermission = await _permissionService
        .requestMicrophonePermission();
    if (!hasPermission) {
      emit(state.copyWith(permissionDenied: true));
      return;
    }

    // 1. Önce mikrofon donanımının ve AVAudioSession'ın tamamen açılmasını bekle.
    await _audioService.startRecording();
    if (isClosed) return;

    // 2. Mikrofon gerçekten kayda başladığı an UI'ı güncelle ve sayacı başlat.
    emit(
      state.copyWith(
        permissionDenied: false,
        step: RecordStep.recording,
        recordDuration: Duration.zero,
      ),
    );

    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      emit(
        state.copyWith(
          recordDuration: state.recordDuration + const Duration(seconds: 1),
        ),
      );
    });
  }

  Future<void> pauseRecording() async {
    _timer?.cancel();
    await _audioService.pauseRecording();
    emit(state.copyWith(step: RecordStep.paused));
  }

  Future<void> resumeRecording() async {
    await _audioService.resumeRecording();
    _startTimer();
    emit(state.copyWith(step: RecordStep.recording));
  }

  Future<void> stopRecording() async {
    _timer?.cancel();
    final path = await _audioService.stopRecording();

    if (isClosed) return;

    if (path != null) {
      // Kaydedilen dosyayı ortak oynatıcıya önceden yükle (Play'e basılınca gecikme olmasın).
      final loadedDuration = await _audioPlayerService.prepareLocalPreview(
        id: AppAudioPlayerService.recordPreviewId,
        filePath: path,
      );
      final total =
          (loadedDuration != null && loadedDuration > Duration.zero)
          ? loadedDuration
          : state.recordDuration;

      if (isClosed) return;
      emit(
        state.copyWith(
          step: RecordStep.review,
          audioPath: () => path,
          previewTotalDuration: total,
          previewPosition: Duration.zero,
          isPreviewPlaying: false,
        ),
      );
    } else {
      emit(
        state.copyWith(
          step: RecordStep.failure,
          errorMessage: () => 'Ses kaydı alınamadı.',
        ),
      );
    }
  }

  Future<void> discardRecording() async {
    _timer?.cancel();
    await _audioPlayerService.stopIfActive(
      AppAudioPlayerService.recordPreviewId,
    );
    await _audioService.cancelRecording();

    if (isClosed) return;

    emit(const RecordAudioState(step: RecordStep.initial));
  }

  Future<void> togglePlayPreview() async {
    final path = state.audioPath;
    if (path == null || path.isEmpty) return;

    if (state.isPreviewPlaying) {
      await _audioPlayerService.pauseIfActive(
        AppAudioPlayerService.recordPreviewId,
      );
    } else {
      await _audioPlayerService.playOrResume(
        id: AppAudioPlayerService.recordPreviewId,
        source: path,
        isLocalFile: true,
      );
    }
  }

  /// Paylaşım (upload) başlamadan önce önizleme oynatımını duraklatır.
  Future<void> pausePreview() async {
    await _audioPlayerService.pauseIfActive(
      AppAudioPlayerService.recordPreviewId,
    );
  }

  Future<void> seekPreview(Duration position) async {
    await _audioPlayerService.seek(
      AppAudioPlayerService.recordPreviewId,
      position,
    );
    if (!isClosed) {
      emit(state.copyWith(previewPosition: position));
    }
  }

  /// Başarılı paylaşım sonrasında diskte birikmemesi için geçici `.m4a`
  /// dosyasını siler ve önizleme oturumunu kapatır.
  Future<void> cleanupUploadedFile() async {
    final path = state.audioPath;
    await _audioPlayerService.stopIfActive(
      AppAudioPlayerService.recordPreviewId,
    );
    await _audioService.deleteRecordingFile(path);
  }

  Future<void> openAppSettings() async {
    await _permissionService.openSettings();
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _audioPlayerService.trackListenable.removeListener(_onAudioTrackChanged);
    _audioPlayerService.positionListenable.removeListener(
      _onAudioPositionChanged,
    );

    if (state.step == RecordStep.recording || state.step == RecordStep.paused) {
      await _audioService.cancelRecording();
    }
    await _audioPlayerService.stopIfActive(
      AppAudioPlayerService.recordPreviewId,
    );
    return super.close();
  }
}
