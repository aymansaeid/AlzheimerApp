import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/care_network/domain/entities/care_team_member.dart';
import 'package:mobile/features/care_network/domain/repositories/care_network_repository.dart';
import 'package:mobile/features/map_viewer/domain/entities/patient_entity.dart';
import 'package:mobile/features/map_viewer/domain/entities/safe_zone_entity.dart';
import 'package:mobile/features/map_viewer/domain/repositories/i_tracking_repository.dart';
import 'package:mobile/features/map_viewer/domain/usecases/disconnect_tracking_usecase.dart';
import 'package:mobile/features/map_viewer/domain/usecases/get_follower_location_stream_usecase.dart';
import 'package:mobile/features/map_viewer/domain/usecases/load_tracked_patients_usecase.dart';
import 'package:mobile/features/map_viewer/domain/usecases/remove_safe_zone_usecase.dart';
import 'package:mobile/features/map_viewer/domain/usecases/set_safe_zone_usecase.dart';
import 'package:mobile/features/map_viewer/domain/usecases/watch_tracked_patients_usecase.dart';
import 'package:mobile/features/map_viewer/presentation/bloc/tracker_map_bloc.dart';
import 'package:mobile/features/map_viewer/presentation/bloc/tracker_map_event.dart';
import 'package:mobile/features/map_viewer/presentation/bloc/tracker_map_state.dart';

class _FakeTrackingRepository implements ITrackingRepository {
  final StreamController<List<PatientEntity>> patientsController =
      StreamController<List<PatientEntity>>.broadcast();
  final StreamController<LatLng> followerController =
      StreamController<LatLng>.broadcast();

  int followerListenCount = 0;
  int followerCancelCount = 0;

  @override
  Stream<List<PatientEntity>> watchPatients() => patientsController.stream;

  @override
  Future<Either<Failure, List<PatientEntity>>>
      loadInitialPatientsAndConnectHub() async => const Right([]);

  @override
  Future<Either<Failure, void>> setSafeZone({
    required String patientId,
    required SafeZoneEntity safeZone,
  }) async =>
      const Right(null);

  @override
  Future<Either<Failure, void>> removeSafeZone({
    required String patientId,
    required String safeZoneId,
  }) async =>
      const Right(null);

  @override
  Stream<LatLng> getFollowerLocationStream() {
    followerListenCount++;
    return followerController.stream.transform(
      StreamTransformer.fromHandlers(
        handleDone: (sink) => sink.close(),
      ),
    );
  }

  @override
  Future<void> disconnectRealtime({bool clearCache = false}) async {}

  Future<void> dispose() async {
    await patientsController.close();
    await followerController.close();
  }
}

class _FakeCareNetworkRepository implements CareNetworkRepository {
  final _networkController = StreamController<void>.broadcast();
  final _adminController = StreamController<String>.broadcast();

  @override
  Stream<void> get onNetworkChanged => _networkController.stream;

  @override
  Stream<String> get onAdminTransferred => _adminController.stream;

  @override
  Future<Either<Failure, String>> generateInvite(String patientId) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<CareTeamMember>>> getCareTeam(
    String patientId,
  ) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> leaveTeam(String patientId) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> removeTeamMember(
    String patientId,
    String followerId,
  ) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> transferAdminRights(
    String patientId,
    String newAdminId,
  ) =>
      throw UnimplementedError();

  Future<void> dispose() async {
    await _networkController.close();
    await _adminController.close();
  }
}

void main() {
  late _FakeTrackingRepository trackingRepository;
  late _FakeCareNetworkRepository careNetworkRepository;
  late TrackerMapBloc bloc;

  setUp(() {
    trackingRepository = _FakeTrackingRepository();
    careNetworkRepository = _FakeCareNetworkRepository();
    bloc = TrackerMapBloc(
      WatchTrackedPatientsUseCase(trackingRepository),
      LoadTrackedPatientsUseCase(trackingRepository),
      DisconnectTrackingUseCase(trackingRepository),
      SetSafeZoneUseCase(trackingRepository),
      RemoveSafeZoneUseCase(trackingRepository),
      GetFollowerLocationStreamUseCase(trackingRepository),
      careNetworkRepository,
    );
  });

  tearDown(() async {
    await bloc.close();
    await trackingRepository.dispose();
    await careNetworkRepository.dispose();
  });

  test(
    'FollowerLocationTrackingStopped cancels GPS stream while preserving cached location, and Requested resumes it',
    () async {
      bloc.add(const TrackerMapStarted());
      await Future<void>.delayed(Duration.zero);

      expect(trackingRepository.followerController.hasListener, isTrue);
      expect(trackingRepository.followerListenCount, 1);

      const firstPos = LatLng(41.0082, 28.9784);
      trackingRepository.followerController.add(firstPos);
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.followerLocation, firstPos);
      expect(
        bloc.state.followerLocationStatus,
        FollowerLocationStatus.available,
      );

      // Leave map tab / go to background -> GPS stream must stop
      bloc.add(const FollowerLocationTrackingStopped());
      await Future<void>.delayed(Duration.zero);

      expect(trackingRepository.followerController.hasListener, isFalse);
      expect(bloc.state.followerLocation, firstPos);

      // Return to map tab -> GPS stream resumes cleanly
      bloc.add(const FollowerLocationTrackingRequested());
      await Future<void>.delayed(Duration.zero);

      expect(trackingRepository.followerController.hasListener, isTrue);
      expect(trackingRepository.followerListenCount, 2);

      const secondPos = LatLng(41.01, 28.98);
      trackingRepository.followerController.add(secondPos);
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.followerLocation, secondPos);
    },
  );
}
