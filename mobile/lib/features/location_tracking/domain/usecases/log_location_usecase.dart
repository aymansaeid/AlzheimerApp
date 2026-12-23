import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/failures.dart';
import '../repositories/location_repository.dart';

/// Arka plan konum servisinden gelen konum ve pil verisini sunucuya kaydetmek
/// için kullanılan domain kullanım senaryosudur.
@lazySingleton
class LogLocationUseCase {
  /// Konum gönderimini gerçekleştiren soyut repository bağımlılığı.
  final LocationRepository repository;

  /// Verilen [repository] ile kullanım senaryosunu oluşturur.
  LogLocationUseCase(this.repository);

  /// [params] içindeki konum ve pil bilgilerini repository üzerinden iletir.
  Future<Either<Failure, void>> call(LogLocationParams params) async {
    return await repository.sendLocationLog(
      latitude: params.latitude,
      longitude: params.longitude,
      accuracy: params.accuracy,
      batteryLevel: params.batteryLevel,
      isCharging: params.isCharging,
    );
  }
}

/// [LogLocationUseCase] çağrısında taşınan konum ve pil parametreleridir.
class LogLocationParams {
  /// Enlem derecesi.
  final double latitude;

  /// Boylam derecesi.
  final double longitude;

  /// Opsiyonel GPS doğruluk yarıçapı (metre).
  final double? accuracy;

  /// Opsiyonel pil yüzdesi (0-100).
  final int? batteryLevel;

  /// Cihazın şarjda olup olmadığı.
  final bool? isCharging;

  /// Gönderilecek konum ve pil parametrelerini oluşturur.
  const LogLocationParams({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.batteryLevel,
    this.isCharging,
  });
}
