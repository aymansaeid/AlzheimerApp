import 'dart:io';
import 'dart:math';

import 'package:audio_session/audio_session.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'app_audio_player_service.dart';

/// Mikrofon üzerinden ses kaydı alma ve geçici kayıt dosyalarını yönetme servisi.
///
/// Önizleme oynatımı bu servisten ayrılmış ve uygulama genelindeki tek
/// [AppAudioPlayerService] örneğine taşınmıştır; böylece kayıt ve oynatma
/// oturumlarının çakışması engellenir.
abstract class AudioRecordService {
  Future<void> startRecording();
  Future<void> pauseRecording();
  Future<void> resumeRecording();
  Future<String?> stopRecording();
  Future<void> cancelRecording();
  Future<void> deleteRecordingFile(String? path);
}

@LazySingleton(as: AudioRecordService)
class AudioRecordServiceImpl implements AudioRecordService {
  final AppAudioPlayerService _audioPlayerService;

  AudioRecorder? _recorder;
  String? _currentRecordingPath;

  AudioRecordServiceImpl(this._audioPlayerService);

  @override
  Future<void> startRecording() async {
    // Mikrofon açılmadan önce çalan herhangi bir sesi durdur (AudioSession çakışmasını önler).
    // Feed kartlarının yarıda kalmış dinleme sürelerini korur (clearSavedPositions: false).
    await _audioPlayerService.stop();

    if (_recorder != null) {
      try {
        await _recorder!.dispose();
      } catch (_) {}
      _recorder = null;
    }

    _recorder = AudioRecorder();

    final appDir = await getApplicationDocumentsDirectory();
    final recordsDir = Directory('${appDir.path}/records');
    if (!await recordsDir.exists()) {
      await recordsDir.create(recursive: true);
    }

    final randomId = Random().nextInt(100000);
    final fileName =
        'rec_${DateTime.now().microsecondsSinceEpoch}_$randomId.m4a';
    _currentRecordingPath = '${recordsDir.path}/$fileName';

    // startRecording çağrıldığı an mikrofon doğrudan başlar (ekstra konfigürasyon gecikmesi yok).
    await _recorder!.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: _currentRecordingPath!,
    );
  }

  @override
  Future<void> pauseRecording() async {
    await _recorder?.pause();
  }

  @override
  Future<void> resumeRecording() async {
    await _recorder?.resume();
  }

  @override
  Future<String?> stopRecording() async {
    // Son kelimenin dosyaya akması için kısa emniyet payı.
    await Future.delayed(const Duration(milliseconds: 150));

    final path = await _recorder?.stop();
    await _recorder?.dispose();
    _recorder = null;

    // Mikrofon oturumunu serbest bırak ki önizleme oynatımı temiz AudioSession ile açılsın.
    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
    } catch (_) {}

    return path ?? _currentRecordingPath;
  }

  @override
  Future<void> cancelRecording() async {
    if (_recorder != null) {
      try {
        await _recorder!.stop();
        // Mikrofon oturumunu işletim sisteminden söker.
        await _recorder!.dispose();
      } catch (_) {}
      _recorder = null;
    }

    // İşletim sistemi ses oturumunu kapat.
    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
    } catch (_) {}

    // Diskte kalan geçici çöp dosyayı sil.
    await deleteRecordingFile(_currentRecordingPath);
    _currentRecordingPath = null;
  }

  @override
  Future<void> deleteRecordingFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
      if (_currentRecordingPath == path) {
        _currentRecordingPath = null;
      }
    } catch (_) {
      // Geçici dosya temizleme hatası ana akışı kesmemeli.
    }
  }
}
