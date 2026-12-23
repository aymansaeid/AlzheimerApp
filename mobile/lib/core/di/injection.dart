import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../features/location_tracking/data/datasources/location_remote_datasource.dart';
import '../../features/location_tracking/data/repositories/location_repository.dart';
import '../../features/location_tracking/domain/repositories/location_repository.dart';
import '../../features/location_tracking/domain/usecases/log_location_usecase.dart';
import '../network/dio_client.dart';
import '../network/interceptors/auth_interceptor.dart';
import '../network/interceptors/logging_interceptor.dart';
import 'injection.config.dart';

/// Ön plan (ana Flutter UI isolate'ı) için standart `GetIt` servis locator'ı.
final GetIt getIt = GetIt.instance;

/// Arka plan konum servisi isolate'ı için ana uygulamadan tamamen yalıtılmış
/// ayrı `GetIt` örneğidir.
///
/// Dart isolate'ları belleği paylaşmadığı için `location_bg_service.dart`
/// içinde yalnızca konum gönderimi, pil ve ağ kontrolü için gereken hafif
/// bağımlılıklar bu container'a kaydedilir.
final GetIt bgGetIt = GetIt.asNewInstance();

/// Ön plan (ana uygulama) için tüm `injectable` bağımlılıklarını kaydeder ve
/// `DioClient` örneğini uygulama açılışında önceden çözümler.
@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies() async {
  await getIt.init();
  // Ön planda DioClient'ı interceptor ayarlarıyla birlikte önceden çözümle.
  getIt<DioClient>();
}

/// İzole arka plan konum servisi (`onStart` / `onIosBackground`) için
/// hafifletilmiş bağımlılık grafiğini [bgGetIt] üzerine kaydeder.
///
/// Yalnızca `FlutterSecureStorage`, `Dio` + `AuthInterceptor`, konum veri
/// kaynağı/repository/usecase, `Battery` ve `Connectivity` kayıtlarını açarak
/// arka plan isolate'ının bellek kullanımını düşük tutar.
void configureBackgroundDependencies() {
  if (!bgGetIt.isRegistered<FlutterSecureStorage>()) {
    bgGetIt.registerLazySingleton<FlutterSecureStorage>(
      () => const FlutterSecureStorage(),
    );
  }
  if (!bgGetIt.isRegistered<Dio>()) {
    bgGetIt.registerLazySingleton<Dio>(() => Dio());
  }
  if (!bgGetIt.isRegistered<AuthInterceptor>()) {
    bgGetIt.registerFactory<AuthInterceptor>(
      () => AuthInterceptor(bgGetIt<FlutterSecureStorage>()),
    );
  }
  if (!bgGetIt.isRegistered<LoggingInterceptor>()) {
    bgGetIt.registerFactory<LoggingInterceptor>(() => LoggingInterceptor());
  }
  if (!bgGetIt.isRegistered<DioClient>()) {
    bgGetIt.registerLazySingleton<DioClient>(
      () => DioClient(
        bgGetIt<Dio>(),
        bgGetIt<AuthInterceptor>(),
        null,
        bgGetIt<LoggingInterceptor>(),
      ),
    );
  }
  if (!bgGetIt.isRegistered<LocationRemoteDataSource>()) {
    bgGetIt.registerLazySingleton<LocationRemoteDataSource>(
      () => LocationRemoteDataSourceImpl(bgGetIt<Dio>()),
    );
  }
  if (!bgGetIt.isRegistered<LocationRepository>()) {
    bgGetIt.registerLazySingleton<LocationRepository>(
      () => LocationRepositoryImpl(
        remoteDataSource: bgGetIt<LocationRemoteDataSource>(),
      ),
    );
  }
  if (!bgGetIt.isRegistered<LogLocationUseCase>()) {
    bgGetIt.registerLazySingleton<LogLocationUseCase>(
      () => LogLocationUseCase(bgGetIt<LocationRepository>()),
    );
  }
  if (!bgGetIt.isRegistered<Battery>()) {
    bgGetIt.registerLazySingleton<Battery>(() => Battery());
  }
  if (!bgGetIt.isRegistered<Connectivity>()) {
    bgGetIt.registerLazySingleton<Connectivity>(() => Connectivity());
  }

  // Arka plandaki izole alanda DioClient'ın interceptor ve ayarlarının
  // yüklenmesi için eagerly resolve işlemini yapıyoruz
  bgGetIt<DioClient>();
}
