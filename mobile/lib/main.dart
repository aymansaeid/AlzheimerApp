import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/cache/app_audio_cache_manager.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/system_theme_builder.dart';
import 'core/theme/theme_cubit.dart';
import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/widgets/keyboard_dismiss_scope.dart';
import 'features/location_tracking/data/services/location_bg_service.dart';
import 'features/notifications/data/datasources/network_sync_flag_storage.dart';
import 'features/notifications/data/datasources/notification_local_data_source.dart';
import 'features/notifications/service/notification_service.dart';
import 'features/onboarding/domain/repositories/app_onboarding_repository.dart';
import 'features/connectivity_overlay/presentation/widgets/connectivity_overlay_host.dart';
import 'features/permission_overlay/presentation/widgets/permission_overlay_host.dart';
import 'firebase_options.dart';

// Arka planda bildirimleri yakalayan fonksiyon
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Backend tüm push bildirimlerinde `notification` + `data` gönderdiği için
  // arka planda/kapalı durumda banner sistem tarafından otomatik gösterilir;
  // burada tekrar yerel bildirim göstermeyerek çift bildirimi önleriz.
  if (message.data['type']?.toString().trim() == 'NETWORK_UPDATED') {
    await NetworkSyncFlagStorage.markPending(
      patientId: message.data['patientId']?.toString(),
    );
  }
  debugPrint(
    'Arka plan bildirimi: ${message.messageId} (type=${message.data['type']})',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(
    _firebaseMessagingBackgroundHandler,
  );

  await configureDependencies();
  // Kalıcı ses süresi önbelleğini uygulama açılışında belleğe yükle.
  AppAudioCacheManager.init(getIt<SharedPreferences>());

  await getIt<AppOnboardingRepository>().hasCompletedOnboarding();
  await getIt<NotificationLocalDataSource>().init();
  await LocationBgService.initializeService();
  await getIt<NotificationService>().initialize();

  getIt<AuthBloc>().add(AuthCheckRequested());

  runApp(const AlzheimerApp());
}

class AlzheimerApp extends StatelessWidget {
  const AlzheimerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<AuthBloc>()),
        BlocProvider.value(value: getIt<ThemeCubit>()),
      ],
      child: ThemeModeAppBuilder(
        builder: (context, effectiveThemeMode) {
          return MaterialApp.router(
            title: 'AlzCare',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: effectiveThemeMode,
            routerConfig: appRouter,
            builder: (context, child) {
              final brightness = Theme.of(context).brightness;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: AppTheme.systemOverlayStyleFor(brightness),
                child: KeyboardDismissScope(
                  child: ConnectivityOverlayHost(
                    child: PermissionOverlayHost(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
