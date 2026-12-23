import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/location_tracking/data/datasources/location_remote_datasource.dart';
import '../../domain/repositories/location_repository.dart';
import '../models/location_log_model.dart';

/// Konum gönderimi domain sözleşmesini uzak veri kaynağına bağlayan
/// `LocationRepository` uygulamasıdır.
@LazySingleton(as: LocationRepository)
class LocationRepositoryImpl implements LocationRepository {
  /// Konum loglarını HTTP üzerinden sunucuya yazan uzak veri kaynağı.
  final LocationRemoteDataSource remoteDataSource;

  /// Verilen [remoteDataSource] ile repository örneğini oluşturur.
  LocationRepositoryImpl({required this.remoteDataSource});

  /// Cihazdan alınan [latitude], [longitude], [accuracy], [batteryLevel] ve
  /// [isCharging] bilgilerini `LocationLogModel` nesnesine dönüştürüp gönderir.
  ///
  /// Başarı durumunda `Right(null)`, hata durumunda `ErrorHandler.toFailure`
  /// ile dönüştürülmüş `Left(Failure)` döndürür.
  @override
  Future<Either<Failure, void>> sendLocationLog({
    required double latitude,
    required double longitude,
    double? accuracy,
    int? batteryLevel,
    bool? isCharging,
  }) async {
    try {
      // Ham sensör verilerini API sözleşmesine uygun modele çevir.
      final model = LocationLogModel.fromDevice(
        latitude: latitude,
        longitude: longitude,
        accuracy: accuracy,
        batteryLevel: batteryLevel,
        isCharging: isCharging,
      );

      await remoteDataSource.logLocation(model);
      return const Right(null);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'LocationRepositoryImpl.sendLocationLog',
          stackTrace: stack,
        ),
      );
    }
  }
}
