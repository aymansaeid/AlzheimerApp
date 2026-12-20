import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mobile/core/cache/app_audio_cache_manager.dart';
import 'package:mobile/core/services/app_audio_player_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Platform kanallarına bağımlı olmadan [AppAudioPlayerService] davranışını
/// deterministik biçimde doğrulayan sahte [AudioPlayer].
class _FakeAudioPlayer extends Fake implements AudioPlayer {
  final _stateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();

  bool _playing = false;
  ProcessingState _processingState = ProcessingState.idle;
  Duration? _duration;
  Duration _position = Duration.zero;

  int setFilePathCalls = 0;
  int setUrlCalls = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  int stopCalls = 0;
  final List<Duration> seekHistory = [];

  Completer<void>? nextLoadGate;
  Duration durationToReturn = const Duration(seconds: 30);

  @override
  bool get playing => _playing;

  @override
  ProcessingState get processingState => _processingState;

  @override
  Duration? get duration => _duration;

  @override
  Duration get position => _position;

  @override
  Stream<PlayerState> get playerStateStream => _stateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration> createPositionStream({
    int steps = 800,
    Duration minPeriod = const Duration(milliseconds: 200),
    Duration maxPeriod = const Duration(milliseconds: 200),
  }) => _positionController.stream;

  @override
  Stream<Duration?> get durationStream => _durationController.stream;

  @override
  Future<Duration?> setFilePath(
    String filePath, {
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async {
    setFilePathCalls++;
    if (nextLoadGate != null) {
      final gate = nextLoadGate!;
      nextLoadGate = null;
      await gate.future;
    }
    _duration = durationToReturn;
    _processingState = ProcessingState.ready;
    _position = initialPosition ?? Duration.zero;
    _durationController.add(_duration);
    _stateController.add(PlayerState(_playing, _processingState));
    return _duration;
  }

  @override
  Future<Duration?> setUrl(
    String url, {
    Map<String, String>? headers,
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async {
    setUrlCalls++;
    if (nextLoadGate != null) {
      final gate = nextLoadGate!;
      nextLoadGate = null;
      await gate.future;
    }
    _duration = durationToReturn;
    _processingState = ProcessingState.ready;
    _position = initialPosition ?? Duration.zero;
    _durationController.add(_duration);
    _stateController.add(PlayerState(_playing, _processingState));
    return _duration;
  }

  @override
  Future<void> play() async {
    playCalls++;
    _playing = true;
    _stateController.add(PlayerState(_playing, _processingState));
  }

  /// Gerçek iOS/Android native oynatıcıların pause anında önceki frame
  /// zamanına geri dönmesini simüle etmek için opsiyonel değer.
  Duration? snapBackPositionOnPause;

  @override
  Future<void> pause() async {
    pauseCalls++;
    _playing = false;
    if (snapBackPositionOnPause != null) {
      _position = snapBackPositionOnPause!;
      _positionController.add(_position);
    }
    _stateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _playing = false;
    _processingState = ProcessingState.idle;
    _stateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    final target = position ?? Duration.zero;
    seekHistory.add(target);
    _position = target;
    if (_processingState == ProcessingState.completed) {
      _processingState = ProcessingState.ready;
    }
    _positionController.add(target);
  }

  void emitPosition(Duration pos) {
    _position = pos;
    _positionController.add(pos);
  }

  void emitCompleted() {
    _playing = false;
    _processingState = ProcessingState.completed;
    _stateController.add(PlayerState(false, ProcessingState.completed));
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    AppAudioCacheManager.resetForTesting();
    AppAudioCacheManager.init(prefs);
  });

  group('AppAudioPlayerService', () {
    test(
      'B kaydı başlatıldığında A durur ama A pozisyonunu korur; A tekrar açılınca kaldığı yerden devam eder',
      () async {
        final fakePlayer = _FakeAudioPlayer();
        final service = AppAudioPlayerService.forTesting(
          playerFactory: () => fakePlayer,
        );
        addTearDown(service.dispose);

        await service.playOrResume(
          id: 'mem_a',
          source: '/tmp/a.m4a',
          isLocalFile: true,
        );
        fakePlayer.emitPosition(const Duration(seconds: 12));
        await Future<void>.delayed(Duration.zero);

        expect(service.currentTrack.activeId, 'mem_a');
        expect(service.currentTrack.isPlaying, isTrue);
        expect(service.currentPosition, const Duration(seconds: 12));

        // B kaydını başlat -> A durmalı ancak 00:12 pozisyonunu korumalı.
        await service.playOrResume(
          id: 'mem_b',
          source: '/tmp/b.m4a',
          isLocalFile: true,
        );

        expect(service.currentTrack.activeId, 'mem_b');
        expect(service.currentTrack.isPlaying, isTrue);
        expect(
          service.savedPositionFor('mem_a'),
          const Duration(seconds: 12),
        );

        // Tekrar A kaydına dönünce 00:12'ye sararak devam etmeli.
        fakePlayer.seekHistory.clear();
        await service.playOrResume(
          id: 'mem_a',
          source: '/tmp/a.m4a',
          isLocalFile: true,
        );

        expect(service.currentTrack.activeId, 'mem_a');
        expect(fakePlayer.seekHistory, contains(const Duration(seconds: 12)));
        expect(service.currentPosition, const Duration(seconds: 12));
      },
    );

    test(
      'Ses sona ulaştığında (completed) pozisyon 00:00 olur ve kayıtlı pozisyon temizlenir',
      () async {
        final fakePlayer = _FakeAudioPlayer();
        final service = AppAudioPlayerService.forTesting(
          playerFactory: () => fakePlayer,
        );
        addTearDown(service.dispose);

        await service.playOrResume(
          id: 'mem_a',
          source: '/tmp/a.m4a',
          isLocalFile: true,
        );
        fakePlayer.emitPosition(const Duration(seconds: 29));
        await Future<void>.delayed(Duration.zero);

        fakePlayer.emitCompleted();
        await Future<void>.delayed(Duration.zero);

        expect(service.currentTrack.status, AudioPlaybackStatus.paused);
        expect(service.currentPosition, Duration.zero);
        expect(service.savedPositionFor('mem_a'), Duration.zero);
      },
    );

    test(
      'Aynı kayıt duraklatılıp devam ettirildiğinde dosya yeniden yüklenmez (sıfır gecikme)',
      () async {
        final fakePlayer = _FakeAudioPlayer();
        final service = AppAudioPlayerService.forTesting(
          playerFactory: () => fakePlayer,
        );
        addTearDown(service.dispose);

        await service.playOrResume(
          id: 'mem_a',
          source: '/tmp/a.m4a',
          isLocalFile: true,
        );
        expect(fakePlayer.setFilePathCalls, 1);

        await service.pause();
        expect(service.currentTrack.status, AudioPlaybackStatus.paused);

        await service.playOrResume(
          id: 'mem_a',
          source: '/tmp/a.m4a',
          isLocalFile: true,
        );
        expect(fakePlayer.setFilePathCalls, 1);
        expect(service.currentTrack.status, AudioPlaybackStatus.playing);
      },
    );

    test(
      'Asenkron yükleme sırasında pause veya başka bir kayıt gelirse eski istek iptal olur',
      () async {
        final fakePlayer = _FakeAudioPlayer();
        final gate = Completer<void>();
        fakePlayer.nextLoadGate = gate;

        final service = AppAudioPlayerService.forTesting(
          playerFactory: () => fakePlayer,
        );
        addTearDown(service.dispose);

        // Yavaş yüklenen A başlatılır.
        final slowLoad = service.playOrResume(
          id: 'mem_slow',
          source: '/tmp/slow.m4a',
          isLocalFile: true,
        );
        await Future<void>.delayed(Duration.zero);
        expect(service.currentTrack.status, AudioPlaybackStatus.loading);

        // Yükleme bitmeden sekme değişimi / arka plan nedeniyle pause çağrılır.
        await service.pause();
        expect(service.currentTrack.status, AudioPlaybackStatus.idle);

        // Eski yükleme tamamlansa bile çalmaya başlamamalı.
        gate.complete();
        await slowLoad;

        expect(fakePlayer.playCalls, 0);
        expect(service.currentTrack.status, AudioPlaybackStatus.idle);
      },
    );

    test(
      'Uygulama arka plana atıldığında (paused/hidden) aktif ses duraklatılır ve pozisyon korunur',
      () async {
        final fakePlayer = _FakeAudioPlayer();
        final service = AppAudioPlayerService.forTesting(
          playerFactory: () => fakePlayer,
        );
        addTearDown(service.dispose);

        await service.playOrResume(
          id: 'mem_a',
          source: '/tmp/a.m4a',
          isLocalFile: true,
        );
        fakePlayer.emitPosition(const Duration(seconds: 8));
        await Future<void>.delayed(Duration.zero);

        service.didChangeAppLifecycleState(AppLifecycleState.paused);
        await Future<void>.delayed(Duration.zero);

        expect(service.currentTrack.status, AudioPlaybackStatus.paused);
        expect(service.savedPositionFor('mem_a'), const Duration(seconds: 8));
      },
    );

    test(
      'stopIfActive yalnızca ilgili kayıt aktifse durdurur; stop(clearSavedPositions: true) tüm pozisyonları temizler',
      () async {
        final fakePlayer = _FakeAudioPlayer();
        final service = AppAudioPlayerService.forTesting(
          playerFactory: () => fakePlayer,
        );
        addTearDown(service.dispose);

        await service.playOrResume(
          id: 'mem_a',
          source: '/tmp/a.m4a',
          isLocalFile: true,
        );
        fakePlayer.emitPosition(const Duration(seconds: 7));
        await Future<void>.delayed(Duration.zero);

        // Farklı bir kayıt silindiğinde aktif kayıt etkilenmemeli.
        await service.stopIfActive('mem_other');
        expect(service.currentTrack.activeId, 'mem_a');
        expect(service.currentTrack.isPlaying, isTrue);

        // Aktif kayıt silindiğinde durmalı ve pozisyonu temizlenmeli.
        await service.stopIfActive('mem_a');
        expect(service.currentTrack.status, AudioPlaybackStatus.idle);
        expect(service.savedPositionFor('mem_a'), Duration.zero);

        // Logout / hasta değişimi senaryosu:
        await service.playOrResume(
          id: 'mem_b',
          source: '/tmp/b.m4a',
          isLocalFile: true,
        );
        fakePlayer.emitPosition(const Duration(seconds: 5));
        await Future<void>.delayed(Duration.zero);

        await service.stop(clearSavedPositions: true);
        expect(service.currentTrack.status, AudioPlaybackStatus.idle);
        expect(service.savedPositionFor('mem_b'), Duration.zero);
      },
    );

    test(
      'Duraklatma anında native oynatıcı önceki saniyeye geri düşse bile slider olduğu milisaniyede sabit kalır ve devam ederken geri sıçramaz',
      () async {
        final fakePlayer = _FakeAudioPlayer()
          ..durationToReturn = const Duration(seconds: 3)
          ..snapBackPositionOnPause = const Duration(seconds: 2);
        final service = AppAudioPlayerService.forTesting(
          playerFactory: () => fakePlayer,
        );
        addTearDown(service.dispose);

        await service.playOrResume(
          id: 'short_clip',
          source: '/tmp/short.m4a',
          isLocalFile: true,
        );

        // 3 saniyelik kaydın 2.80 saniyesindeyken duraklat.
        fakePlayer.emitPosition(const Duration(milliseconds: 2800));
        await Future<void>.delayed(Duration.zero);
        expect(service.currentPosition, const Duration(milliseconds: 2800));

        // Pause sırasında native oynatıcı 2.00 saniyesini yayınlasa bile slider 2.80'de sabit kalmalı.
        await service.pause();
        await Future<void>.delayed(Duration.zero);
        expect(service.currentPosition, const Duration(milliseconds: 2800));
        expect(
          service.savedPositionFor('short_clip'),
          const Duration(milliseconds: 2800),
        );

        // Devam ettirildiğinde native drift (>150ms) telafi edilmeli ve geride kalan event'ler yok sayılmalı.
        fakePlayer.seekHistory.clear();
        await service.playOrResume(
          id: 'short_clip',
          source: '/tmp/short.m4a',
          isLocalFile: true,
        );
        expect(
          fakePlayer.seekHistory,
          contains(const Duration(milliseconds: 2800)),
        );

        fakePlayer.emitPosition(const Duration(milliseconds: 2100));
        await Future<void>.delayed(Duration.zero);
        expect(service.currentPosition, const Duration(milliseconds: 2800));

        // İlerleyen yeni pozisyon normal şekilde yansıtılmalı.
        fakePlayer.emitPosition(const Duration(milliseconds: 2860));
        await Future<void>.delayed(Duration.zero);
        expect(service.currentPosition, const Duration(milliseconds: 2860));

        // Kullanıcının elle geriye sarması (seek) anında çalışmalı.
        await service.seek('short_clip', const Duration(milliseconds: 500));
        expect(service.currentPosition, const Duration(milliseconds: 500));
      },
    );
  });

  group('AppAudioCacheManager kalıcı süre önbelleği', () {
    test(
      'cacheDuration SharedPreferences üzerine yazar ve yeniden init edilince okunur',
      () async {
        const url = 'https://example.com/audio/1.m4a';
        AppAudioCacheManager.cacheDuration(url, const Duration(seconds: 42));
        await Future<void>.delayed(Duration.zero);

        expect(
          AppAudioCacheManager.getCachedDuration(url),
          const Duration(seconds: 42),
        );

        // Uygulama yeniden başlatılmış gibi bellek içi önbelleği sıfırlayıp tekrar init et.
        final prefs = await SharedPreferences.getInstance();
        AppAudioCacheManager.resetForTesting();
        AppAudioCacheManager.init(prefs);

        expect(
          AppAudioCacheManager.getCachedDuration(url),
          const Duration(seconds: 42),
        );
      },
    );
  });
}
