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

// 1. Ön plan (Main App) için standart GetIt instance'ınız
final GetIt getIt = GetIt.instance;

// 2. Arka plan (Background Isolate) için tamamen izole yepyeni GetIt instance'ı
final GetIt bgGetIt = GetIt.asNewInstance();

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
// Ön plan için başlatıcı (main.dart içinden çağrılacak)
Future<void> configureDependencies() async {
  await getIt.init();
  // Ön planda DioClient'ı eagerly resolve ediyoruz
  getIt<DioClient>();
}

// ARKA PLAN İÇİN HAFİFLETİLMİŞ BAŞLATICI (location_bg_service.dart içinden çağrılacak)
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
