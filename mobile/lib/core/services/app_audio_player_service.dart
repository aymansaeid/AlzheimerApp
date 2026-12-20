import 'dart:async';
import 'dart:collection';

import 'package:audio_session/audio_session.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../cache/app_audio_cache_manager.dart';

/// Merkezi ses oynatıcının yaşam döngüsü durumları.
enum AudioPlaybackStatus { idle, loading, playing, paused, error }

/// Aktif oynatılan/seçili ses kaydının hafif durum modeli.
///
/// Pozisyon (saniye) bilgisi bilinçli olarak bu sınıftan ayrılmıştır; böylece
/// oynatma sırasında 200ms'de bir gelen pozisyon güncellemeleri yalnızca aktif
/// kartı yeniden çizer, listedeki diğer pasif kartlar hiç rebuild olmaz.
class AudioPlaybackTrackState extends Equatable {
  final String? activeId;
  final String? activeSource;
  final AudioPlaybackStatus status;
  final Duration duration;
  final String? errorMessage;

  const AudioPlaybackTrackState({
    this.activeId,
    this.activeSource,
    this.status = AudioPlaybackStatus.idle,
    this.duration = Duration.zero,
    this.errorMessage,
  });

  const AudioPlaybackTrackState.idle() : this();

  bool get isPlaying => status == AudioPlaybackStatus.playing;
  bool get isLoading => status == AudioPlaybackStatus.loading;

  AudioPlaybackTrackState copyWith({
    String? Function()? activeId,
    String? Function()? activeSource,
    AudioPlaybackStatus? status,
    Duration? duration,
    String? Function()? errorMessage,
  }) {
    return AudioPlaybackTrackState(
      activeId: activeId != null ? activeId() : this.activeId,
      activeSource: activeSource != null ? activeSource() : this.activeSource,
      status: status ?? this.status,
      duration: duration ?? this.duration,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    activeId,
    activeSource,
    status,
    duration,
    errorMessage,
  ];
}

/// Uygulama genelinde TEK bir [AudioPlayer] örneğini yöneten merkezi ses servisi.
///
/// Neden tek paylaşımlı player?
/// 1. Aynı anda iki sesin (feed kartları, profil detayı, kayıt önizlemesi)
///    çakışması mimari olarak imkansız hale gelir.
/// 2. `ListView.builder` kartları ekran dışına çıktığında widget dispose olsa bile
///    player serviste yaşadığı için ses kaydırırken kesilmez.
/// 3. Ekrandaki her kart için ayrı native ExoPlayer/AVPlayer açılmadığı için
///    batarya, RAM ve oynatma başlatma gecikmesi minimumda tutulur.
/// 4. Uygulama arka plana geçtiğinde (`WidgetsBindingObserver`) veya telefon
///    araması / kulaklık çıkması gibi OS kesintilerinde (`AudioSession`) ses
///    otomatik olarak duraklatılır.
@lazySingleton
class AppAudioPlayerService with WidgetsBindingObserver {
  /// Kayıt ekranındaki önizleme kartı için ayrılmış sabit kimlik.
  static const String recordPreviewId = '__record_audio_preview__';

  /// Bellekte saklanacak en fazla kayıtlı pozisyon sayısı (LRU).
  static const int _maxSavedPositions = 50;

  final AudioPlayer Function() _playerFactory;
  final Future<String?> Function(String url) _cachedFilePathResolver;
  final bool _enableAudioSession;
  final bool _registerLifecycleObserver;

  AudioPlayer? _player;
  AudioSession? _audioSession;
  bool _audioSessionInitialized = false;
  bool _lifecycleObserverRegistered = false;
  bool _isHandlingCompletion = false;
  bool _disposed = false;

  /// Duraklatma sonrası devam ederken native oynatıcının (AVPlayer/ExoPlayer)
  /// bir önceki frame zamanını yayınlayarak slider'ı geriye zıplatmasını
  /// engelleyen taban pozisyon. Elle seek yapıldığında veya native pozisyon
  /// bu değere ulaştığında temizlenir.
  Duration? _positionFloorOnResume;

  /// Asenkron yükleme yarışlarını (ör. A yüklenirken B'ye basılması veya
  /// sekmeye geçilmesi) iptal etmek için artan istek sayacı.
  int _requestToken = 0;

  /// Her ses kaydının son kaldığı süreyi tutar. Kullanıcı A çalarken B'ye
  /// geçerse A'nın süresi burada saklanır (00:00'a sıfırlanmaz); yalnızca
  /// ses sona ulaştığında veya logout/hasta değişiminde sıfırlanır.
  final LinkedHashMap<String, Duration> _savedPositions = LinkedHashMap();

  final ValueNotifier<AudioPlaybackTrackState> _trackNotifier = ValueNotifier(
    const AudioPlaybackTrackState.idle(),
  );
  final ValueNotifier<Duration> _positionNotifier = ValueNotifier(
    Duration.zero,
  );

  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  StreamSubscription<void>? _becomingNoisySub;

  AppAudioPlayerService()
    : _playerFactory = AudioPlayer.new,
      _cachedFilePathResolver = AppAudioCacheManager.getCachedFilePath,
      _enableAudioSession = true,
      _registerLifecycleObserver = true;

  @visibleForTesting
  AppAudioPlayerService.forTesting({
    required AudioPlayer Function() playerFactory,
    Future<String?> Function(String url)? cachedFilePathResolver,
    bool enableAudioSession = false,
    bool registerLifecycleObserver = false,
  }) : _playerFactory = playerFactory,
       _cachedFilePathResolver =
           cachedFilePathResolver ?? ((_) async => null),
       _enableAudioSession = enableAudioSession,
       _registerLifecycleObserver = registerLifecycleObserver;

  /// Aktif parça ve oynatma durumu dinleyicisi (tüm kartlar bunu dinler).
  ValueListenable<AudioPlaybackTrackState> get trackListenable =>
      _trackNotifier;

  /// Aktif parçanın anlık pozisyon dinleyicisi (yalnızca aktif kart dinler).
  ValueListenable<Duration> get positionListenable => _positionNotifier;

  AudioPlaybackTrackState get currentTrack => _trackNotifier.value;
  Duration get currentPosition => _positionNotifier.value;

  /// [id] için bilinen son pozisyonu döner.
  /// Aktif parça ise canlı pozisyonu, pasif parça ise daha önce kaldığı süreyi döner.
  Duration savedPositionFor(String id) {
    if (_trackNotifier.value.activeId == id) {
      return _positionNotifier.value;
    }
    return _savedPositions[id] ?? Duration.zero;
  }

  /// Bir ses kaydını başlatır veya duraklatıldığı yerden devam ettirir.
  Future<void> playOrResume({
    required String id,
    required String source,
    bool isLocalFile = false,
  }) async {
    if (_disposed) return;

    final trimmedSource = source.trim();
    if (trimmedSource.isEmpty) return;

    final current = _trackNotifier.value;

    // Aynı kayıt zaten yükleniyorsa çift tıklamayı yok say.
    if (current.activeId == id &&
        current.status == AudioPlaybackStatus.loading) {
      return;
    }

    // Aynı kayıt zaten çalıyorsa ek işlem yapma.
    if (current.activeId == id &&
        current.status == AudioPlaybackStatus.playing) {
      return;
    }

    // Aynı kayıt zaten tek player'da yüklü ve duraklatılmışsa dosyayı tekrar
    // yüklemeden anında devam et (sıfır gecikme).
    if (current.activeId == id &&
        current.activeSource == trimmedSource &&
        current.status == AudioPlaybackStatus.paused &&
        _player != null) {
      await _ensureAudioSessionActive();
      final total = _player!.duration ?? current.duration;
      final frozenPosition = _positionNotifier.value;
      if (_player!.processingState == ProcessingState.completed ||
          (total > Duration.zero &&
              frozenPosition >= total - const Duration(milliseconds: 50))) {
        await _player!.seek(Duration.zero);
        _positionNotifier.value = Duration.zero;
        _positionFloorOnResume = null;
        _savedPositions.remove(id);
      } else {
        // Pause sırasında native oynatıcı önceki frame'e kaydıysa (ör. 2.8s -> 2.0s),
        // hem sesin tekrar etmemesi hem slider'ın geri düşmemesi için dondurulan
        // milisaniyeye hizala ve taban korumasını etkinleştir.
        final nativeDrift = frozenPosition - _player!.position;
        if (nativeDrift > const Duration(milliseconds: 150)) {
          await _player!.seek(frozenPosition);
        }
        _positionFloorOnResume = frozenPosition;
      }
      _trackNotifier.value = current.copyWith(
        status: AudioPlaybackStatus.playing,
        errorMessage: () => null,
      );
      unawaited(_player!.play());
      return;
    }

    // Başka bir kayıt aktifse önce mevcut pozisyonunu koruyarak anında duraklat.
    // State'i pause() öncesinde loading'e çekerek native pause event'inin eski
    // kaydın pozisyonunu geriye çekmesini engelle.
    final previousId = current.activeId;
    final previousPosition = _positionNotifier.value;

    final token = ++_requestToken;
    final resumePosition = _savedPositions[id] ?? Duration.zero;
    final cachedDuration = isLocalFile
        ? Duration.zero
        : (AppAudioCacheManager.getCachedDuration(trimmedSource) ??
              Duration.zero);

    if (previousId != null && previousId != id) {
      _savePosition(previousId, previousPosition);
    }

    _positionFloorOnResume = null;
    _positionNotifier.value = resumePosition;
    _trackNotifier.value = AudioPlaybackTrackState(
      activeId: id,
      activeSource: trimmedSource,
      status: AudioPlaybackStatus.loading,
      duration: cachedDuration,
    );

    if (previousId != null && previousId != id) {
      await _player?.pause();
      if (_isStaleRequest(token)) return;
    }

    try {
      final player = await _ensurePlayerReady();
      if (_isStaleRequest(token)) return;

      await _ensureAudioSessionActive();
      if (_isStaleRequest(token)) return;

      final isRemote =
          !isLocalFile &&
          (trimmedSource.startsWith('http://') ||
              trimmedSource.startsWith('https://'));

      String? cachedPath;
      if (isRemote) {
        cachedPath = await _cachedFilePathResolver(trimmedSource);
        if (_isStaleRequest(token)) return;
      }

      if (cachedPath != null) {
        await player.setFilePath(cachedPath);
      } else if (isRemote) {
        await player.setUrl(trimmedSource);
      } else {
        await player.setFilePath(trimmedSource);
      }

      if (_isStaleRequest(token)) return;

      final loadedDuration = player.duration ?? cachedDuration;
      if (isRemote && loadedDuration > Duration.zero) {
        AppAudioCacheManager.cacheDuration(trimmedSource, loadedDuration);
      }

      // Daha önce yarıda kalmış bir süreden devam ediliyorsa oraya sar.
      Duration effectivePosition = Duration.zero;
      if (resumePosition > Duration.zero &&
          (loadedDuration == Duration.zero ||
              resumePosition <
                  loadedDuration - const Duration(milliseconds: 50))) {
        await player.seek(resumePosition);
        if (_isStaleRequest(token)) return;
        effectivePosition = resumePosition;
      } else if (resumePosition > Duration.zero) {
        _savedPositions.remove(id);
      }

      _positionNotifier.value = effectivePosition;
      _trackNotifier.value = AudioPlaybackTrackState(
        activeId: id,
        activeSource: trimmedSource,
        status: AudioPlaybackStatus.playing,
        duration: loadedDuration,
      );

      unawaited(player.play());
    } on PlayerInterruptedException {
      // Kullanıcı yükleme sırasında başka bir sese geçtiyse veya çıktıysa normaldir.
    } catch (_) {
      if (_isStaleRequest(token)) return;
      _trackNotifier.value = AudioPlaybackTrackState(
        activeId: id,
        activeSource: trimmedSource,
        status: AudioPlaybackStatus.error,
        duration: cachedDuration,
        errorMessage: 'Ses kaydı oynatılamadı.',
      );
    }
  }

  /// Lokal ses kaydı önizlemesini (ör. RecordAudioScreen) tek player'a önceden yükler.
  /// Otomatik oynatma başlatmaz; Play'e basıldığında gecikmesiz çalmasını sağlar.
  Future<Duration?> prepareLocalPreview({
    required String id,
    required String filePath,
  }) async {
    if (_disposed) return null;

    final current = _trackNotifier.value;
    if (current.activeId != null && current.activeId != id) {
      _savePosition(current.activeId!, _positionNotifier.value);
      await _player?.pause();
    }

    final token = ++_requestToken;
    _savedPositions.remove(id);
    _positionNotifier.value = Duration.zero;
    _trackNotifier.value = AudioPlaybackTrackState(
      activeId: id,
      activeSource: filePath,
      status: AudioPlaybackStatus.loading,
      duration: Duration.zero,
    );

    try {
      final player = await _ensurePlayerReady();
      if (_isStaleRequest(token)) return null;

      await player.setFilePath(filePath);
      if (_isStaleRequest(token)) return null;

      final loadedDuration = player.duration ?? Duration.zero;
      _positionNotifier.value = Duration.zero;
      _trackNotifier.value = AudioPlaybackTrackState(
        activeId: id,
        activeSource: filePath,
        status: AudioPlaybackStatus.paused,
        duration: loadedDuration,
      );
      return loadedDuration;
    } on PlayerInterruptedException {
      return null;
    } catch (_) {
      if (_isStaleRequest(token)) return null;
      _trackNotifier.value = AudioPlaybackTrackState(
        activeId: id,
        activeSource: filePath,
        status: AudioPlaybackStatus.error,
        errorMessage: 'Önizleme hazırlanamadı.',
      );
      return null;
    }
  }

  /// Aktif sesi duraklatır ve bulunduğu süreyi korur.
  /// Devam eden bir asenkron yükleme varsa onun da oynatmaya geçmesini iptal eder.
  Future<void> pause() async {
    if (_disposed) return;

    final current = _trackNotifier.value;
    if (current.status == AudioPlaybackStatus.idle) return;

    // Devam eden bir yükleme varsa iptal et.
    if (current.status == AudioPlaybackStatus.loading) {
      _requestToken++;
      if (current.activeId != null) {
        _savePosition(current.activeId!, _positionNotifier.value);
      }
      _trackNotifier.value = const AudioPlaybackTrackState.idle();
      return;
    }

    final frozenPosition = _positionNotifier.value;
    if (current.activeId != null) {
      _savePosition(current.activeId!, frozenPosition);
    }

    // State'i _player.pause() öncesinde paused yap ki native oynatıcının
    // duraklatma anında yayınlayacağı önceki frame zamanı slider'ı geri çekmesin.
    _positionFloorOnResume = null;
    if (current.status == AudioPlaybackStatus.playing) {
      _trackNotifier.value = current.copyWith(
        status: AudioPlaybackStatus.paused,
      );
    }

    if (_player != null && _player!.playing) {
      await _player!.pause();
    }
  }

  /// Yalnızca [id] aktif kayıt ise duraklatır.
  Future<void> pauseIfActive(String id) async {
    if (_trackNotifier.value.activeId == id) {
      await pause();
    }
  }

  /// Belirtilen [id] için konumu günceller.
  /// Aktif kayıt ise player'ı doğrudan sarar; pasif kartta sürüklendiyse hedef
  /// süreyi saklayarak bir sonraki oynatmada oradan başlamasını sağlar.
  Future<void> seek(String id, Duration position) async {
    if (_disposed) return;

    final clamped = position < Duration.zero ? Duration.zero : position;
    // Kullanıcının elle ileri veya geri sarması her zaman doğrudan uygulanır.
    _positionFloorOnResume = null;
    _savePosition(id, clamped);

    if (_trackNotifier.value.activeId == id && _player != null) {
      _positionNotifier.value = clamped;
      await _player!.seek(clamped);
    }
  }

  /// Oynatıcıyı tamamen durdurur ve aktif parçayı sıfırlar.
  ///
  /// [clearSavedPositions] true verildiğinde (ör. logout veya hasta değişimi)
  /// tüm kayıtların kaldığı süreler de temizlenir. Mikrofon kaydı başlarken false
  /// bırakılarak feed'deki yarıda kalmış dinleme pozisyonları korunur.
  Future<void> stop({bool clearSavedPositions = false}) async {
    if (_disposed) return;

    _requestToken++;

    final current = _trackNotifier.value;
    if (clearSavedPositions) {
      _savedPositions.clear();
    } else if (current.activeId != null &&
        current.activeId != recordPreviewId) {
      _savePosition(current.activeId!, _positionNotifier.value);
    }

    // State'i player.stop() öncesinde sıfırla ki player'dan dönen idle/paused
    // event'i eski activeId için pozisyonu tekrar yazmasın.
    _positionFloorOnResume = null;
    _positionNotifier.value = Duration.zero;
    _trackNotifier.value = const AudioPlaybackTrackState.idle();

    try {
      await _player?.stop();
    } catch (_) {}
  }

  /// Belirli bir kayıt silindiğinde veya kapatıldığında (ör. anı silme,
  /// kayıt önizleme iptali) aktifse durdurur ve kayıtlı pozisyonunu temizler.
  Future<void> stopIfActive(String id, {bool clearSavedPosition = true}) async {
    if (_trackNotifier.value.activeId == id) {
      await stop(clearSavedPositions: false);
    }
    if (clearSavedPosition) {
      _savedPositions.remove(id);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Uygulama arka plana atıldığında veya gizlendiğinde çalan sesi duraklat.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(pause());
    }
  }

  Future<AudioPlayer> _ensurePlayerReady() async {
    if (_registerLifecycleObserver && !_lifecycleObserverRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _lifecycleObserverRegistered = true;
    }

    if (_player != null) return _player!;

    final player = _playerFactory();
    _player = player;

    _playerStateSub = player.playerStateStream.listen(_handlePlayerState);
    // ~60 FPS (16ms) akıcı slider hareketi: just_audio bu akışı native kanala
    // gitmeden saf Dart tarafında hesaplar ve oynatma durduğunda timer'ı
    // otomatik kapatır (boştayken batarya tüketimi sıfırdır).
    _positionSub = player
        .createPositionStream(
          steps: 1000,
          minPeriod: const Duration(milliseconds: 16),
          maxPeriod: const Duration(milliseconds: 16),
        )
        .listen(_handlePositionUpdate);
    _durationSub = player.durationStream.listen(_handleDurationUpdate);

    return player;
  }

  Future<void> _ensureAudioSessionActive() async {
    if (!_enableAudioSession) return;
    try {
      if (!_audioSessionInitialized) {
        final session = await AudioSession.instance;
        await session.configure(const AudioSessionConfiguration.speech());
        _audioSession = session;
        _audioSessionInitialized = true;

        // Telefon araması, alarm veya başka bir uygulama ses odağını aldığında duraklat.
        _interruptionSub = session.interruptionEventStream.listen((event) {
          if (event.begin) {
            unawaited(pause());
          }
        });

        // Kulaklık bağlantısı kesildiğinde sesin hoparlörden patlamaması için duraklat.
        _becomingNoisySub = session.becomingNoisyEventStream.listen((_) {
          unawaited(pause());
        });
      }
      await _audioSession?.setActive(true);
    } catch (_) {
      // AudioSession hataları oynatmayı tamamen engellememeli.
    }
  }

  void _handlePlayerState(PlayerState state) {
    if (_disposed) return;

    final current = _trackNotifier.value;
    if (current.activeId == null) return;

    // Ses sonuna ulaştığında başa (00:00) sıfırla ve duraklatılmış hale getir.
    // Re-entrancy koruması: pause/seek sırasında gelen tekrarlı completed
    // event'lerinin sonsuz döngüye girmesini engeller.
    if (state.processingState == ProcessingState.completed) {
      if (_isHandlingCompletion) return;
      _isHandlingCompletion = true;
      final activeId = current.activeId!;
      _positionFloorOnResume = null;
      _savedPositions.remove(activeId);
      _positionNotifier.value = Duration.zero;
      _trackNotifier.value = current.copyWith(
        status: AudioPlaybackStatus.paused,
      );
      unawaited(_resetPlayerToStartAfterCompletion());
      return;
    }

    if (current.status == AudioPlaybackStatus.loading) {
      return;
    }

    // Play'in hemen ardından Pause çağrıldığında kuyrukta kalmış eski
    // playing=true event'inin durumu tekrar playing'e çevirmesini engelle.
    if (state.playing && !(_player?.playing ?? false)) {
      return;
    }

    final nextStatus = state.playing
        ? AudioPlaybackStatus.playing
        : AudioPlaybackStatus.paused;
    if (current.status != nextStatus) {
      if (nextStatus == AudioPlaybackStatus.paused) {
        _savePosition(current.activeId!, _positionNotifier.value);
      }
      _trackNotifier.value = current.copyWith(status: nextStatus);
    }
  }

  Future<void> _resetPlayerToStartAfterCompletion() async {
    try {
      // Önce başa sararak processingState'i completed'dan ready'e geçir, ardından duraklat.
      await _player?.seek(Duration.zero);
      await _player?.pause();
    } catch (_) {
    } finally {
      _isHandlingCompletion = false;
    }
  }

  void _handlePositionUpdate(Duration position) {
    if (_disposed) return;

    final current = _trackNotifier.value;
    // Yalnızca aktif olarak oynatılırken gelen pozisyonları yansıt;
    // paused/loading/idle durumlarında native oynatıcının gecikmeli veya
    // bir önceki frame'e yuvarlanmış event'leri slider'ı geri çekemesin.
    if (current.activeId == null ||
        current.status != AudioPlaybackStatus.playing) {
      return;
    }

    // Duraklatma sonrası devam ederken native pozisyon dondurulan değere
    // yetişene kadar geriye düşen event'leri yok say.
    final floor = _positionFloorOnResume;
    if (floor != null) {
      if (position < floor) {
        return;
      }
      _positionFloorOnResume = null;
    }

    final clamped =
        (current.duration > Duration.zero && position > current.duration)
        ? current.duration
        : position;
    _positionNotifier.value = clamped;
  }

  void _handleDurationUpdate(Duration? duration) {
    if (_disposed || duration == null || duration <= Duration.zero) return;

    final current = _trackNotifier.value;
    if (current.activeId == null || current.duration == duration) return;

    _trackNotifier.value = current.copyWith(duration: duration);

    final source = current.activeSource;
    if (source != null &&
        (source.startsWith('http://') || source.startsWith('https://'))) {
      AppAudioCacheManager.cacheDuration(source, duration);
    }
  }

  void _savePosition(String id, Duration position) {
    _savedPositions.remove(id);
    if (position > Duration.zero) {
      _savedPositions[id] = position;
      while (_savedPositions.length > _maxSavedPositions) {
        _savedPositions.remove(_savedPositions.keys.first);
      }
    }
  }

  bool _isStaleRequest(int token) => _disposed || token != _requestToken;

  @disposeMethod
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _requestToken++;

    if (_lifecycleObserverRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _lifecycleObserverRegistered = false;
    }

    await _interruptionSub?.cancel();
    await _becomingNoisySub?.cancel();
    await _playerStateSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();

    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;

    _trackNotifier.dispose();
    _positionNotifier.dispose();
  }
}
