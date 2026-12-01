import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/alert_entity.dart';
import '../../domain/repositories/alert_repository.dart';
import '../datasources/alert_remote_data_source.dart';

@LazySingleton(as: AlertRepository)
class AlertRepositoryImpl implements AlertRepository {
  final AlertRemoteDataSource remoteDataSource;
  final StreamController<String> _alertsChangedController =
      StreamController<String>.broadcast();

  AlertRepositoryImpl(this.remoteDataSource);

  @override
  Stream<String> get onAlertsChanged => _alertsChangedController.stream;

  @override
  Future<Either<Failure, List<AlertEntity>>> getPatientAlerts(
    String patientId,
  ) async {
    try {
      final alerts = await remoteDataSource.getPatientAlerts(patientId);
      return Right(alerts);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> markAlertAsRead(String alertId) async {
    try {
      await remoteDataSource.markAlertAsRead(alertId);
      _alertsChangedController.add(alertId);
      return const Right(unit);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> markAllAlertsAsRead(String patientId) async {
    try {
      final marked = await remoteDataSource.markAllAlertsAsRead(patientId);
      _alertsChangedController.add('bulk');
      return Right(marked);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteAlert(String alertId) async {
    try {
      await remoteDataSource.deleteAlert(alertId);
      _alertsChangedController.add('deleted:$alertId');
      return const Right(unit);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> deleteAllAlerts(String patientId) async {
    try {
      final deleted = await remoteDataSource.deleteAllAlerts(patientId);
      _alertsChangedController.add('deleted_all');
      return Right(deleted);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> triggerEmergencyAlert({
    double? latitude,
    double? longitude,
    String? message,
  }) async {
    try {
      await remoteDataSource.triggerEmergencyAlert(
        latitude: latitude,
        longitude: longitude,
        message: message,
      );
      return const Right(unit);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
