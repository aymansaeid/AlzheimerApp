import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/features/location_tracking/data/services/location_bg_service.dart';
import 'package:mobile/features/map_viewer/domain/repositories/i_tracking_repository.dart';
import 'package:mobile/features/notifications/domain/repository/notification_repository.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/repositories/auth_repository.dart';
import 'package:mobile/features/caregiver/domain/usecases/get_followed_patients.dart';
import 'package:mobile/features/onboarding/domain/usecases/check_has_admin_usecase.dart';
import '../../domain/entities/user.dart';

class _AuthStartupStatusUpdated extends AuthEvent {
  final String message;

  const _AuthStartupStatusUpdated(this.message);

  @override
  List<Object?> get props => [message];
}

class _SetupCheckResult {
  final bool? isSetupComplete;
  final Failure? failure;

  const _SetupCheckResult.success(bool value)
    : isSetupComplete = value,
      failure = null;

  const _SetupCheckResult.failure(Failure this.failure)
    : isSetupComplete = null;

  bool get isSuccess => failure == null;
}

@lazySingleton
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase _loginUseCase;
  final RegisterUseCase _registerUseCase;
  final LogoutUseCase _logoutUseCase;
  final AuthRepository _authRepository;
  final GetFollowedPatients _getFollowedPatients;
  final CheckHasAdminUseCase _checkHasAdminUseCase;
  final ConnectivityService _connectivityService;

  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _retryTimer;
  Timer? _slowConnectionTimer;
  bool _waitingForConnectivityForAuthCheck = false;

  @visibleForTesting
  Duration startupRetryDelay = const Duration(seconds: 3);

  @visibleForTesting
  Duration slowConnectionHintDelay = const Duration(seconds: 3);

  AuthBloc(
    this._loginUseCase,
    this._registerUseCase,
    this._logoutUseCase,
    this._authRepository,
    this._getFollowedPatients,
    this._checkHasAdminUseCase,
    this._connectivityService,
  ) : super(AuthInitial()) {
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthProfilePhotoUpdated>(_onUserAvatarUpdated);
    on<AuthUserProfileUpdated>(_onUserProfileUpdated);
    on<AuthUserRefreshed>(_onUserRefreshed);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthCheckRequested>(_onCheckAuthStatus);
    on<_AuthStartupStatusUpdated>(_onStartupStatusUpdated);

    _connectivitySubscription = _connectivityService.onStatusChanged.listen((
      isConnected,
    ) {
      if (isConnected && _waitingForConnectivityForAuthCheck) {
        _waitingForConnectivityForAuthCheck = false;
        add(AuthCheckRequested());
      }
    });
  }

  void _cancelStartupTimers() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _slowConnectionTimer?.cancel();
    _slowConnectionTimer = null;
  }

  void _scheduleAuthCheckRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(startupRetryDelay, () {
      if (!isClosed && state is AuthLoading) {
        add(AuthCheckRequested());
      }
    });
  }

  void _onStartupStatusUpdated(
    _AuthStartupStatusUpdated event,
    Emitter<AuthState> emit,
  ) {
    if (state is AuthLoading) {
      emit(AuthLoading(statusMessage: event.message));
    }
  }

  Future<_SetupCheckResult> _checkSetupComplete(User user) async {
    if (user.role == 'patient') {
      final result = await _checkHasAdminUseCase(user.id);
      return result.fold(
        _SetupCheckResult.failure,
        _SetupCheckResult.success,
      );
    } else if (user.role == 'caregiver') {
      final result = await _getFollowedPatients();
      return result.fold(
        _SetupCheckResult.failure,
        (patients) => _SetupCheckResult.success(patients.isNotEmpty),
      );
    }
    return const _SetupCheckResult.success(true);
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    _cancelStartupTimers();
    _waitingForConnectivityForAuthCheck = false;
    emit(const AuthLoading());
    final result = await _loginUseCase(event.email, event.password);

    await result.fold(
      (failure) async => emit(AuthError(failure.message)),
      (user) async {
        if (user.role != 'patient') {
          unawaited(LocationBgService.stopTracking());
          unawaited(
            getIt<NotificationRepository>().cancelAllMedicationReminders(),
          );
        }
        final setupResult = await _checkSetupComplete(user);
        if (!setupResult.isSuccess) {
          emit(AuthError(setupResult.failure!.message));
          return;
        }
        emit(
          AuthAuthenticated(user, isSetupComplete: setupResult.isSetupComplete!),
        );
      },
    );
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    _cancelStartupTimers();
    _waitingForConnectivityForAuthCheck = false;
    emit(const AuthLoading());
    final result = await _registerUseCase(
      event.email,
      event.password,
      event.fullName,
      event.phone,
      event.role,
      profilePhotoUrl: event.profilePhotoUrl,
    );

    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user, isSetupComplete: false)),
    );
  }

  void _onUserAvatarUpdated(
    AuthProfilePhotoUpdated event,
    Emitter<AuthState> emit,
  ) {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      final updatedUser = currentState.user.copyWith(
        profilePhotoUrl: event.profilePhotoUrl,
        clearProfilePhotoUrl: event.profilePhotoUrl == null,
      );
      emit(
        AuthAuthenticated(
          updatedUser,
          isSetupComplete: currentState.isSetupComplete,
        ),
      );
    }
  }

  void _onUserProfileUpdated(
    AuthUserProfileUpdated event,
    Emitter<AuthState> emit,
  ) {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      final updatedUser = currentState.user.copyWith(
        fullName: event.fullName,
        email: event.email,
        phone: event.phone,
        clearPhone: event.phone != null && event.phone!.isEmpty,
      );
      emit(
        AuthAuthenticated(
          updatedUser,
          isSetupComplete: currentState.isSetupComplete,
        ),
      );
    }
  }

  void _onUserRefreshed(
    AuthUserRefreshed event,
    Emitter<AuthState> emit,
  ) {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      emit(
        AuthAuthenticated(
          event.user,
          isSetupComplete: currentState.isSetupComplete,
        ),
      );
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    _cancelStartupTimers();
    _waitingForConnectivityForAuthCheck = false;

    final currentState = state;
    if (currentState is AuthUnauthenticated) return;
    if (currentState is AuthAuthenticated && currentState.isLoggingOut) return;

    if (currentState is AuthAuthenticated) {
      emit(
        AuthAuthenticated(
          currentState.user,
          isSetupComplete: currentState.isSetupComplete,
          isLoggingOut: true,
        ),
      );
    } else {
      emit(const AuthLoading());
    }

    await LocationBgService.stopTracking();
    if (getIt.isRegistered<ITrackingRepository>()) {
      await getIt<ITrackingRepository>().disconnectRealtime(clearCache: true);
    }
    if (getIt.isRegistered<NotificationRepository>()) {
      final notificationRepo = getIt<NotificationRepository>();
      await notificationRepo.cancelAllMedicationReminders();
      await notificationRepo.cancelAllLocalNotifications();
      if (getIt.isRegistered<NotificationService>()) {
        getIt<NotificationService>().resetFcmSyncState();
        getIt<NotificationService>().clearPendingNotification();
      }
      await _logoutUseCase();
      await notificationRepo.deleteDeviceToken();
    } else {
      await _logoutUseCase();
    }
    emit(AuthUnauthenticated());
  }

  Future<void> _onCheckAuthStatus(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Zaten giriş yapılmışsa tekrar işlem yapma
    if (state is AuthAuthenticated) return;

    _cancelStartupTimers();

    // Retry sırasında ekrandaki bilgilendirme metnini koru
    final currentStatusMessage = state is AuthLoading
        ? (state as AuthLoading).statusMessage
        : null;

    // 1. Splash ekranında bekletmek için Loading yayınla
    emit(AuthLoading(statusMessage: currentStatusMessage));

    // İnternet yokken setup/oturum doğrulamasını beklet; bağlantı gelince yeniden dene
    final hasInternet = await _connectivityService.hasInternetConnection();
    if (!hasInternet) {
      _waitingForConnectivityForAuthCheck = true;
      emit(const AuthLoading(statusMessage: 'İnternet bağlantısı bekleniyor...'));
      return;
    }

    if (currentStatusMessage == 'İnternet bağlantısı bekleniyor...') {
      emit(const AuthLoading(statusMessage: 'Sunucuya bağlanılıyor...'));
    }

    // 2. Storage'dan token kontrolü
    final result = await _authRepository.checkAuthStatus();

    await result.fold(
      (failure) async {
        _cancelStartupTimers();
        _cleanupSessionSideEffects();
        // Token yoksa, süresi dolmuşsa veya geçersizse
        emit(AuthUnauthenticated());
      },
      (user) async {
        if (user.role != 'patient') {
          unawaited(LocationBgService.stopTracking());
          if (getIt.isRegistered<NotificationRepository>()) {
            unawaited(
              getIt<NotificationRepository>().cancelAllMedicationReminders(),
            );
          }
        }

        // İstek uzarsa (ör. Render cold start) kullanıcıya bilgilendirme metni göster
        if (state is AuthLoading && (state as AuthLoading).statusMessage == null) {
          _slowConnectionTimer = Timer(slowConnectionHintDelay, () {
            if (!isClosed && state is AuthLoading) {
              add(const _AuthStartupStatusUpdated('Sunucuya bağlanılıyor...'));
            }
          });
        }

        // Token geçerli, kullanıcının kurulum durumunu kontrol et
        final setupResult = await _checkSetupComplete(user);
        _slowConnectionTimer?.cancel();
        _slowConnectionTimer = null;

        if (setupResult.isSuccess) {
          _cancelStartupTimers();
          emit(
            AuthAuthenticated(
              user,
              isSetupComplete: setupResult.isSetupComplete!,
            ),
          );
          return;
        }

        final failure = setupResult.failure!;

        // Yetki/oturum hatası ise splash'ta takılı kalma, giriş ekranına gönder
        if (failure is UnauthorizedFailure || failure is AuthFailure) {
          _cancelStartupTimers();
          _cleanupSessionSideEffects();
          emit(AuthUnauthenticated());
          return;
        }

        // Geçici bağlantı / sunucu uyanma hatası ise splash'ta bekle ve tekrar dene
        if (ErrorHandler.isTransientConnectionError(failure)) {
          if (!(await _connectivityService.hasInternetConnection())) {
            _waitingForConnectivityForAuthCheck = true;
            emit(
              const AuthLoading(
                statusMessage: 'İnternet bağlantısı bekleniyor...',
              ),
            );
            return;
          }
          emit(const AuthLoading(statusMessage: 'Sunucuya bağlanılıyor...'));
          _scheduleAuthCheckRetry();
          return;
        }

        // Sunucuya bağlanma harici gerçek bir hata (400/403/404/500/parse vb.)
        // Splash'ta takılı kalmak yerine hatayı kullanıcıya göster
        _cancelStartupTimers();
        emit(AuthStartupError(failure.message));
      },
    );
  }

  void _cleanupSessionSideEffects() {
    unawaited(LocationBgService.stopTracking());
    if (getIt.isRegistered<ITrackingRepository>()) {
      unawaited(
        getIt<ITrackingRepository>().disconnectRealtime(clearCache: true),
      );
    }
    if (getIt.isRegistered<NotificationRepository>()) {
      unawaited(
        getIt<NotificationRepository>().cancelAllMedicationReminders(),
      );
    }
  }

  @override
  Future<void> close() async {
    _cancelStartupTimers();
    await _connectivitySubscription?.cancel();
    return super.close();
  }
}
