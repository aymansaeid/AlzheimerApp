import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/di/injection.dart';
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
  bool _waitingForConnectivityForAuthCheck = false;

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

    _connectivitySubscription = _connectivityService.onStatusChanged.listen((
      isConnected,
    ) {
      if (isConnected && _waitingForConnectivityForAuthCheck) {
        _waitingForConnectivityForAuthCheck = false;
        add(AuthCheckRequested());
      }
    });
  }

  Future<bool> _checkSetupComplete(User user) async {
    if (user.role == 'patient') {
      final result = await _checkHasAdminUseCase(user.id);
      return result.fold((_) => false, (hasAdmin) => hasAdmin);
    } else if (user.role == 'caregiver') {
      final result = await _getFollowedPatients();
      return result.fold((_) => false, (patients) => patients.isNotEmpty);
    }
    return true;
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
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
        final isSetup = await _checkSetupComplete(user);
        emit(AuthAuthenticated(user, isSetupComplete: isSetup));
      },
    );
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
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
      emit(AuthLoading());
    }

    await LocationBgService.stopTracking();
    await getIt<ITrackingRepository>().disconnectRealtime(clearCache: true);
    final notificationRepo = getIt<NotificationRepository>();
    await notificationRepo.cancelAllMedicationReminders();
    await notificationRepo.cancelAllLocalNotifications();
    getIt<NotificationService>().resetFcmSyncState();
    getIt<NotificationService>().clearPendingNotification();
    await _logoutUseCase();
    await notificationRepo.deleteDeviceToken();
    emit(AuthUnauthenticated());
  }

  Future<void> _onCheckAuthStatus(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Zaten giriş yapılmışsa tekrar işlem yapma
    if (state is AuthAuthenticated) return;

    // 1. Splash ekranında bekletmek için Loading yayınla
    emit(AuthLoading());

    // İnternet yokken setup/oturum doğrulamasını beklet; bağlantı gelince yeniden dene
    final hasInternet = await _connectivityService.hasInternetConnection();
    if (!hasInternet) {
      _waitingForConnectivityForAuthCheck = true;
      return;
    }

    // 2. Storage'dan token kontrolü
    final result = await _authRepository.checkAuthStatus();

    await result.fold(
      (failure) async {
        unawaited(LocationBgService.stopTracking());
        unawaited(
          getIt<ITrackingRepository>().disconnectRealtime(clearCache: true),
        );
        unawaited(
          getIt<NotificationRepository>().cancelAllMedicationReminders(),
        );
        // Token yoksa, süresi dolmuşsa veya geçersizse
        emit(AuthUnauthenticated());
      },
      (user) async {
        if (user.role != 'patient') {
          unawaited(LocationBgService.stopTracking());
          unawaited(
            getIt<NotificationRepository>().cancelAllMedicationReminders(),
          );
        }
        // Token geçerli, kullanıcının kurulum durumunu kontrol et
        final isSetup = await _checkSetupComplete(user);
        if (!isSetup && !(await _connectivityService.hasInternetConnection())) {
          _waitingForConnectivityForAuthCheck = true;
          return;
        }
        emit(AuthAuthenticated(user, isSetupComplete: isSetup));
      },
    );
  }

  @override
  Future<void> close() async {
    await _connectivitySubscription?.cancel();
    return super.close();
  }
}
