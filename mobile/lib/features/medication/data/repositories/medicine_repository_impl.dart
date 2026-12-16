import 'dart:async';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../notifications/domain/repository/notification_repository.dart';
import '../../domain/entities/medicine.dart';
import '../../domain/repositories/medicine_repository.dart';
import '../datasources/medicine_remote_data_source.dart';
import '../models/medicine_model.dart';

@LazySingleton(as: MedicineRepository)
class MedicineRepositoryImpl implements MedicineRepository {
  final MedicineRemoteDataSource remoteDataSource;
  final NotificationRepository notificationRepository;
  final StreamController<void> _medicinesChangedController =
      StreamController<void>.broadcast();

  MedicineRepositoryImpl(
    this.remoteDataSource,
    this.notificationRepository,
  );

  @override
  Stream<void> get onMedicinesChanged => _medicinesChangedController.stream;

  @override
  Future<Either<Failure, Medicine>> addMedicine(Medicine medicine) async {
    try {
      final model = MedicineModel.fromEntity(medicine);
      final newMedicine = await remoteDataSource.addMedicine(model);
      _medicinesChangedController.add(null);
      return Right(newMedicine);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'MedicineRepositoryImpl.addMedicine',
          stackTrace: stack,
        ),
      );
    }
  }

  bool _isCurrentPatient(String patientId) {
    final authState = getIt<AuthBloc>().state;
    return authState is AuthAuthenticated &&
        authState.user.role == 'patient' &&
        authState.user.id == patientId;
  }

  bool get _isAuthenticatedPatient {
    final authState = getIt<AuthBloc>().state;
    return authState is AuthAuthenticated && authState.user.role == 'patient';
  }

  @override
  Future<Either<Failure, List<Medicine>>> getMedicines(
    String patientId,
  ) async {
    try {
      final medicines = await remoteDataSource.getMedicines(patientId);
      // Yalnızca hasta cihazında yerel bildirimleri senkronize et
      if (_isCurrentPatient(patientId)) {
        unawaited(notificationRepository.syncMedicationReminders(medicines));
      }
      return Right(medicines);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'MedicineRepositoryImpl.getMedicines',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, Medicine>> getMedicineById(String id) async {
    try {
      final medicine = await remoteDataSource.getMedicineById(id);
      return Right(medicine);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'MedicineRepositoryImpl.getMedicineById',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, Medicine>> updateMedicine(
    Medicine medicine,
  ) async {
    try {
      final model = MedicineModel.fromEntity(medicine);
      final updatedMedicine = await remoteDataSource.updateMedicine(model);
      _medicinesChangedController.add(null);
      return Right(updatedMedicine);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'MedicineRepositoryImpl.updateMedicine',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteMedicine(String id) async {
    try {
      await remoteDataSource.deleteMedicine(id);
      // Hasta cihazındaysa silinen ilacın yerel bildirimini de temizle
      if (_isAuthenticatedPatient) {
        unawaited(notificationRepository.cancelMedicationReminders(id));
      }
      _medicinesChangedController.add(null);
      return const Right(null);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'MedicineRepositoryImpl.deleteMedicine',
          stackTrace: stack,
        ),
      );
    }
  }
}
