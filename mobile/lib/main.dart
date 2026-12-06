import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_event.dart';
import 'core/theme/app_theme.dart';
import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'features/location_tracking/data/services/location_bg_service.dart';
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
  debugPrint(
    'Arka plan bildirimi: ${message.messageId} (type=${message.data['type']})',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(
    _firebaseMessagingBackgroundHandler,
  );

  configureDependencies();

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
    return BlocProvider.value(
      value: getIt<AuthBloc>(),
      child: MaterialApp.router(
        title: 'AlzCare',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: appRouter,
        builder: (context, child) {
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
            ),
            child: ConnectivityOverlayHost(
              child: PermissionOverlayHost(
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        },
      ),
    );
  }
}
