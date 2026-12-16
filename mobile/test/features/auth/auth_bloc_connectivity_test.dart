import 'dart:async';

import 'package:dartz/dartz.dart' as dartz;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:mobile/features/auth/domain/usecases/register_usecase.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:mobile/features/caregiver/domain/entities/followed_patient.dart';
import 'package:mobile/features/caregiver/domain/usecases/get_followed_patients.dart';
import 'package:mobile/features/onboarding/domain/usecases/check_has_admin_usecase.dart';

class _FakeConnectivityService implements ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool connected;

  _FakeConnectivityService({required this.connected});

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  @override
  bool? get lastKnownStatus => connected;

  @override
  Future<bool> hasInternetConnection() async => connected;

  @override
  void triggerImmediateCheck() {}

  @override
  void setForeground(bool isForeground) {}

  void setOnline(bool value) {
    connected = value;
    _controller.add(value);
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

class _FakeAuthRepository implements AuthRepository {
  final User user;
  int checkAuthCalls = 0;

  _FakeAuthRepository(this.user);

  @override
  Future<Either<Failure, User>> checkAuthStatus() async {
    checkAuthCalls++;
    return Right(user);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLoginUseCase implements LoginUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRegisterUseCase implements RegisterUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLogoutUseCase implements LogoutUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetFollowedPatients implements GetFollowedPatients {
  final List<dartz.Either<Failure, List<FollowedPatient>>> responses;
  int calls = 0;

  _FakeGetFollowedPatients({
    this.responses = const [dartz.Right([])],
  });

  @override
  Future<dartz.Either<Failure, List<FollowedPatient>>> call() async {
    final index = calls < responses.length ? calls : responses.length - 1;
    calls++;
    return responses[index];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCheckHasAdminUseCase implements CheckHasAdminUseCase {
  final bool hasAdmin;
  int calls = 0;

  _FakeCheckHasAdminUseCase({required this.hasAdmin});

  @override
  Future<Either<Failure, bool>> call(String patientId) async {
    calls++;
    return Right(hasAdmin);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'AuthBloc defers AuthCheckRequested while offline and completes when online',
    () async {
      final user = User(
        id: 'patient-1',
        email: 'patient@example.com',
        role: 'patient',
        fullName: 'Test Patient',
        isActive: true,
        createdAt: DateTime(2026),
      );
      final connectivity = _FakeConnectivityService(connected: false);
      final authRepo = _FakeAuthRepository(user);
      final checkHasAdmin = _FakeCheckHasAdminUseCase(hasAdmin: true);

      final bloc = AuthBloc(
        _FakeLoginUseCase(),
        _FakeRegisterUseCase(),
        _FakeLogoutUseCase(),
        authRepo,
        _FakeGetFollowedPatients(),
        checkHasAdmin,
        connectivity,
      );

      bloc.add(AuthCheckRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state, isA<AuthLoading>());
      expect(authRepo.checkAuthCalls, 0);
      expect(checkHasAdmin.calls, 0);

      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        bloc.state,
        AuthAuthenticated(user, isSetupComplete: true),
      );
      expect(authRepo.checkAuthCalls, 1);
      expect(checkHasAdmin.calls, 1);

      await bloc.close();
      connectivity.dispose();
    },
  );

  test(
    'AuthBloc stays in AuthLoading with connecting message and retries on transient connection error',
    () async {
      final caregiver = User(
        id: 'caregiver-1',
        email: 'caregiver@example.com',
        role: 'caregiver',
        fullName: 'Test Caregiver',
        isActive: true,
        createdAt: DateTime(2026),
      );
      final patient = FollowedPatient(
        patientId: 'patient-1',
        fullName: 'Test Patient',
        isPrimaryAdmin: true,
        joinedAt: DateTime(2026),
      );
      final connectivity = _FakeConnectivityService(connected: true);
      final authRepo = _FakeAuthRepository(caregiver);
      final getFollowedPatients = _FakeGetFollowedPatients(
        responses: [
          const dartz.Left(
            ServerFailure(
              'Bağlantı zaman aşımına uğradı. Lütfen tekrar deneyin.',
              isConnectionError: true,
            ),
          ),
          dartz.Right([patient]),
        ],
      );

      final bloc = AuthBloc(
        _FakeLoginUseCase(),
        _FakeRegisterUseCase(),
        _FakeLogoutUseCase(),
        authRepo,
        getFollowedPatients,
        _FakeCheckHasAdminUseCase(hasAdmin: true),
        connectivity,
      )
        ..startupRetryDelay = const Duration(milliseconds: 40)
        ..slowConnectionHintDelay = const Duration(seconds: 5);

      bloc.add(AuthCheckRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(
        bloc.state,
        const AuthLoading(statusMessage: 'Sunucuya bağlanılıyor...'),
      );
      expect(getFollowedPatients.calls, 1);

      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(
        bloc.state,
        AuthAuthenticated(caregiver, isSetupComplete: true),
      );
      expect(getFollowedPatients.calls, 2);

      await bloc.close();
      connectivity.dispose();
    },
  );

  test(
    'AuthBloc emits AuthStartupError and does not retry on non-connection server error',
    () async {
      final caregiver = User(
        id: 'caregiver-1',
        email: 'caregiver@example.com',
        role: 'caregiver',
        fullName: 'Test Caregiver',
        isActive: true,
        createdAt: DateTime(2026),
      );
      final connectivity = _FakeConnectivityService(connected: true);
      final authRepo = _FakeAuthRepository(caregiver);
      final getFollowedPatients = _FakeGetFollowedPatients(
        responses: const [
          dartz.Left(
            ServerFailure(
              'Sunucu hatası oluştu.',
              statusCode: 500,
              isConnectionError: false,
            ),
          ),
        ],
      );

      final bloc = AuthBloc(
        _FakeLoginUseCase(),
        _FakeRegisterUseCase(),
        _FakeLogoutUseCase(),
        authRepo,
        getFollowedPatients,
        _FakeCheckHasAdminUseCase(hasAdmin: true),
        connectivity,
      )..startupRetryDelay = const Duration(milliseconds: 30);

      bloc.add(AuthCheckRequested());
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(bloc.state, const AuthStartupError('Sunucu hatası oluştu.'));
      expect(getFollowedPatients.calls, 1);

      await bloc.close();
      connectivity.dispose();
    },
  );

  test(
    'AuthBloc emits AuthUnauthenticated on UnauthorizedFailure during setup check',
    () async {
      final caregiver = User(
        id: 'caregiver-1',
        email: 'caregiver@example.com',
        role: 'caregiver',
        fullName: 'Test Caregiver',
        isActive: true,
        createdAt: DateTime(2026),
      );
      final connectivity = _FakeConnectivityService(connected: true);
      final authRepo = _FakeAuthRepository(caregiver);
      final getFollowedPatients = _FakeGetFollowedPatients(
        responses: const [
          dartz.Left(UnauthorizedFailure('Yetkisiz erişim.')),
        ],
      );

      final bloc = AuthBloc(
        _FakeLoginUseCase(),
        _FakeRegisterUseCase(),
        _FakeLogoutUseCase(),
        authRepo,
        getFollowedPatients,
        _FakeCheckHasAdminUseCase(hasAdmin: true),
        connectivity,
      );

      bloc.add(AuthCheckRequested());
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(bloc.state, isA<AuthUnauthenticated>());
      expect(getFollowedPatients.calls, 1);

      await bloc.close();
      connectivity.dispose();
    },
  );
}
