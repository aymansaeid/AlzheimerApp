import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/exceptions.dart';
import '../models/location_log_model.dart';

/// Konum ve pil verilerini backend API'sine gönderen uzak veri kaynağı sözleşmesidir.
abstract class LocationRemoteDataSource {
  /// Hazırlanan [locationModel] kaydını sunucuya gönderir.
  Future<void> logLocation(LocationLogModel locationModel);
}

/// `Dio` istemcisi üzerinden konum kayıtlarını REST API'sine ileten
/// [LocationRemoteDataSource] uygulamasıdır.
@LazySingleton(as: LocationRemoteDataSource)
class LocationRemoteDataSourceImpl implements LocationRemoteDataSource {
  /// Arka plan veya ön plan DI container'ından sağlanan HTTP istemcisi.
  final Dio _dio;

  /// Verilen HTTP istemcisiyle veri kaynağını oluşturur.
  LocationRemoteDataSourceImpl(this._dio);

  /// [locationModel] verisini `/api/Location/log` uç noktasına POST eder.
  ///
  /// Yanıt kodu `200` veya `201` değilse `ServerException` fırlatır; tüm ağ ve
  /// sunucu hataları `ErrorHandler.handle` ile standart istisna tipine çevrilir.
  @override
  Future<void> logLocation(LocationLogModel locationModel) async {
    try {
      // Konum ve pil bilgilerini JSON gövdesi olarak backend'e gönder.
      final response = await _dio.post(
        '/api/Location/log',
        data: locationModel.toJson(),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw ServerException(
          message: 'Konum kaydedilemedi (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'LocationRemoteDataSource.logLocation',
        stackTrace: stack,
      );
    }
  }
}
