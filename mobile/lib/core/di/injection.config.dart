// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:battery_plus/battery_plus.dart' as _i117;
import 'package:dio/dio.dart' as _i361;
import 'package:firebase_storage/firebase_storage.dart' as _i457;
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as _i163;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:image_cropper/image_cropper.dart' as _i184;
import 'package:image_picker/image_picker.dart' as _i183;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../features/auth/data/datasources/auth_remote_data_source.dart'
    as _i107;
import '../../features/auth/data/repositories/auth_repository_impl.dart'
    as _i153;
import '../../features/auth/domain/repositories/auth_repository.dart' as _i787;
import '../../features/auth/domain/usecases/forgot_password_usecase.dart'
    as _i560;
import '../../features/auth/domain/usecases/login_usecase.dart' as _i188;
import '../../features/auth/domain/usecases/logout_usecase.dart' as _i48;
import '../../features/auth/domain/usecases/register_usecase.dart' as _i941;
import '../../features/auth/domain/usecases/reset_password_usecase.dart'
    as _i474;
import '../../features/auth/domain/usecases/verify_reset_code_usecase.dart'
    as _i694;
import '../../features/auth/presentation/bloc/auth_bloc.dart' as _i797;
import '../../features/auth/presentation/cubit/forgot_password_cubit.dart'
    as _i104;
import '../../features/auth/presentation/cubit/register_cubit.dart' as _i759;
import '../../features/care_network/data/datasources/care_network_remote_data_source.dart'
    as _i485;
import '../../features/care_network/data/repositories/care_network_repository_impl.dart'
    as _i517;
import '../../features/care_network/domain/repositories/care_network_repository.dart'
    as _i83;
import '../../features/care_network/domain/usecases/generate_invite_usecase.dart'
    as _i417;
import '../../features/care_network/domain/usecases/get_care_team_usecase.dart'
    as _i240;
import '../../features/care_network/domain/usecases/leave_team_usecase.dart'
    as _i1027;
import '../../features/care_network/domain/usecases/remove_team_member_usecase.dart'
    as _i477;
import '../../features/care_network/domain/usecases/transfer_admin_usecase.dart'
    as _i754;
import '../../features/care_network/domain/usecases/update_member_relationship_usecase.dart'
    as _i674;
import '../../features/care_network/presentation/bloc/care_network_bloc.dart'
    as _i100;
import '../../features/caregiver/data/datasources/dashboard_remote_data_source.dart'
    as _i368;
import '../../features/caregiver/data/repositories/dashboard_repository_impl.dart'
    as _i598;
import '../../features/caregiver/domain/repositories/dashboard_repository.dart'
    as _i445;
import '../../features/caregiver/domain/usecases/get_dashboard_summary.dart'
    as _i1051;
import '../../features/caregiver/domain/usecases/get_followed_patients.dart'
    as _i1031;
import '../../features/caregiver/presentation/bloc/dashboard_bloc.dart'
    as _i844;
import '../../features/connectivity_overlay/presentation/bloc/connectivity_overlay_cubit.dart'
    as _i706;
import '../../features/location_tracking/data/datasources/location_remote_datasource.dart'
    as _i60;
import '../../features/location_tracking/data/repositories/location_repository.dart'
    as _i856;
import '../../features/location_tracking/data/services/location_permission_service.dart'
    as _i960;
import '../../features/location_tracking/domain/repositories/location_repository.dart'
    as _i326;
import '../../features/location_tracking/domain/usecases/log_location_usecase.dart'
    as _i902;
import '../../features/map_viewer/data/datasources/location_hub_data_source.dart'
    as _i168;
import '../../features/map_viewer/data/datasources/tracking_remote_data_source.dart'
    as _i669;
import '../../features/map_viewer/data/repositories/tracking_repository_impl.dart'
    as _i298;
import '../../features/map_viewer/domain/repositories/i_tracking_repository.dart'
    as _i128;
import '../../features/map_viewer/domain/usecases/disconnect_tracking_usecase.dart'
    as _i570;
import '../../features/map_viewer/domain/usecases/get_follower_location_stream_usecase.dart'
    as _i212;
import '../../features/map_viewer/domain/usecases/load_tracked_patients_usecase.dart'
    as _i701;
import '../../features/map_viewer/domain/usecases/remove_safe_zone_usecase.dart'
    as _i651;
import '../../features/map_viewer/domain/usecases/set_safe_zone_usecase.dart'
    as _i61;
import '../../features/map_viewer/domain/usecases/watch_tracked_patients_usecase.dart'
    as _i269;
import '../../features/map_viewer/presentation/bloc/tracker_map_bloc.dart'
    as _i86;
import '../../features/medication/data/datasources/medicine_log_remote_data_source.dart'
    as _i640;
import '../../features/medication/data/datasources/medicine_remote_data_source.dart'
    as _i964;
import '../../features/medication/data/repositories/medicine_log_repository_impl.dart'
    as _i370;
import '../../features/medication/data/repositories/medicine_repository_impl.dart'
    as _i600;
import '../../features/medication/domain/repositories/medicine_log_repository.dart'
    as _i1048;
import '../../features/medication/domain/repositories/medicine_repository.dart'
    as _i185;
import '../../features/medication/domain/usecases/add_medicine_usecase.dart'
    as _i671;
import '../../features/medication/domain/usecases/delete_medicine_usecase.dart'
    as _i886;
import '../../features/medication/domain/usecases/get_daily_logs_usecase.dart'
    as _i788;
import '../../features/medication/domain/usecases/get_medicine_by_id_usecase.dart'
    as _i947;
import '../../features/medication/domain/usecases/get_medicines_usecase.dart'
    as _i660;
import '../../features/medication/domain/usecases/mark_medicine_as_taken_usecase.dart'
    as _i670;
import '../../features/medication/domain/usecases/update_medicine_usecase.dart'
    as _i310;
import '../../features/medication/presentation/bloc/medicine_bloc.dart'
    as _i1015;
import '../../features/memory_content/features/create_audio_post/presentation/cubit/record_audio_cubit.dart'
    as _i784;
import '../../features/memory_content/features/create_text_post/presentation/cubit/create_post_cubit.dart'
    as _i410;
import '../../features/memory_content/features/feed/data/datasources/memory_remote_data_source.dart'
    as _i399;
import '../../features/memory_content/features/feed/data/repositories/firebase_storage_repository_impl.dart'
    as _i331;
import '../../features/memory_content/features/feed/data/repositories/memory_repository_impl.dart'
    as _i405;
import '../../features/memory_content/features/feed/domain/repositories/file_storage_repository.dart'
    as _i314;
import '../../features/memory_content/features/feed/domain/repositories/memory_repository.dart'
    as _i472;
import '../../features/memory_content/features/feed/domain/usecases/create_memory_usecase.dart'
    as _i506;
import '../../features/memory_content/features/feed/domain/usecases/delete_memory_usecase.dart'
    as _i308;
import '../../features/memory_content/features/feed/domain/usecases/get_patient_memories_usecase.dart'
    as _i748;
import '../../features/memory_content/features/feed/domain/usecases/update_memory_usecase.dart'
    as _i418;
import '../../features/memory_content/features/feed/presentation/bloc/memory_bloc.dart'
    as _i426;
import '../../features/notifications/data/datasources/alert_remote_data_source.dart'
    as _i67;
import '../../features/notifications/data/datasources/notification_local_data_source.dart'
    as _i481;
import '../../features/notifications/data/datasources/notification_remote_data_source.dart'
    as _i757;
import '../../features/notifications/data/repositories/alert_repository_impl.dart'
    as _i54;
import '../../features/notifications/data/repositories/notification_repository_impl.dart'
    as _i362;
import '../../features/notifications/domain/repositories/alert_repository.dart'
    as _i376;
import '../../features/notifications/domain/repository/notification_repository.dart'
    as _i1068;
import '../../features/notifications/domain/usecases/delete_alert.dart'
    as _i868;
import '../../features/notifications/domain/usecases/delete_all_alerts.dart'
    as _i397;
import '../../features/notifications/domain/usecases/get_patient_alerts.dart'
    as _i833;
import '../../features/notifications/domain/usecases/mark_alert_as_read.dart'
    as _i857;
import '../../features/notifications/domain/usecases/mark_all_alerts_as_read.dart'
    as _i224;
import '../../features/notifications/domain/usecases/trigger_emergency_alert.dart'
    as _i690;
import '../../features/notifications/presentation/bloc/alert_bloc.dart'
    as _i181;
import '../../features/notifications/service/notification_service.dart'
    as _i105;
import '../../features/onboarding/data/datasources/app_onboarding_local_data_source.dart'
    as _i866;
import '../../features/onboarding/data/datasources/follower_remote_data_source.dart'
    as _i237;
import '../../features/onboarding/data/repositories/app_onboarding_repository_impl.dart'
    as _i662;
import '../../features/onboarding/data/repositories/follower_repository_impl.dart'
    as _i813;
import '../../features/onboarding/domain/repositories/app_onboarding_repository.dart'
    as _i180;
import '../../features/onboarding/domain/repositories/follower_repository.dart'
    as _i1019;
import '../../features/onboarding/domain/usecases/accept_invite_usecase.dart'
    as _i702;
import '../../features/onboarding/domain/usecases/check_has_admin_usecase.dart'
    as _i411;
import '../../features/onboarding/domain/usecases/check_onboarding_status_usecase.dart'
    as _i462;
import '../../features/onboarding/domain/usecases/complete_onboarding_usecase.dart'
    as _i360;
import '../../features/onboarding/domain/usecases/generate_invite_usecase.dart'
    as _i470;
import '../../features/onboarding/presentation/bloc/app_onboarding/app_onboarding_cubit.dart'
    as _i429;
import '../../features/onboarding/presentation/bloc/caregiver_setup/caregiver_setup_bloc.dart'
    as _i454;
import '../../features/onboarding/presentation/bloc/patient_setup/patient_setup_bloc.dart'
    as _i1069;
import '../../features/patient/data/datasources/patient_remote_data_source.dart'
    as _i1012;
import '../../features/patient/data/repositories/patient_repository_impl.dart'
    as _i814;
import '../../features/patient/domain/repositories/patient_repository.dart'
    as _i233;
import '../../features/patient/domain/usecases/get_patient_dashboard_usecase.dart'
    as _i647;
import '../../features/patient/presentation/bloc/patient_dashboard_bloc.dart'
    as _i490;
import '../../features/permission_overlay/data/repositories/permission_overlay_repository_impl.dart'
    as _i723;
import '../../features/permission_overlay/domain/repositories/permission_overlay_repository.dart'
    as _i261;
import '../../features/permission_overlay/domain/usecases/check_required_permissions_usecase.dart'
    as _i304;
import '../../features/permission_overlay/domain/usecases/open_permission_settings_usecase.dart'
    as _i351;
import '../../features/permission_overlay/domain/usecases/request_required_permission_usecase.dart'
    as _i431;
import '../../features/permission_overlay/presentation/bloc/permission_overlay_cubit.dart'
    as _i920;
import '../../features/permission_overlay/services/android_alarm_power_service.dart'
    as _i9;
import '../../features/profile/data/datasources/profile_remote_data_source.dart'
    as _i847;
import '../../features/profile/data/repositories/profile_repository_impl.dart'
    as _i334;
import '../../features/profile/domain/repositories/profile_repository.dart'
    as _i894;
import '../../features/profile/domain/usecases/add_profile_picture_usecase.dart'
    as _i55;
import '../../features/profile/domain/usecases/remove_profile_picture_usecase.dart'
    as _i514;
import '../../features/profile/domain/usecases/update_profile_usecase.dart'
    as _i478;
import '../../features/profile/presentation/bloc/profile_bloc.dart' as _i469;
import '../network/connectivity_service.dart' as _i491;
import '../network/dio_client.dart' as _i667;
import '../network/interceptors/auth_interceptor.dart' as _i745;
import '../network/interceptors/connectivity_interceptor.dart' as _i693;
import '../network/interceptors/logging_interceptor.dart' as _i344;
import '../services/app_audio_player_service.dart' as _i737;
import '../services/audio_record_service.dart' as _i492;
import '../services/media_service.dart' as _i586;
import '../services/permission_service.dart' as _i165;
import '../theme/theme_cubit.dart' as _i611;
import '../theme/theme_local_data_source.dart' as _i736;
import 'register_module.dart' as _i291;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    gh.factory<_i344.LoggingInterceptor>(() => _i344.LoggingInterceptor());
    await gh.lazySingletonAsync<_i460.SharedPreferences>(
      () => registerModule.sharedPreferences,
      preResolve: true,
    );
    gh.lazySingleton<_i361.Dio>(() => registerModule.dio);
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i457.FirebaseStorage>(
      () => registerModule.firebaseStorage,
    );
    gh.lazySingleton<_i183.ImagePicker>(() => registerModule.imagePicker);
    gh.lazySingleton<_i184.ImageCropper>(() => registerModule.imageCropper);
    gh.lazySingleton<_i163.FlutterLocalNotificationsPlugin>(
      () => registerModule.localNotificationsPlugin,
    );
    gh.lazySingleton<_i117.Battery>(() => registerModule.battery);
    gh.lazySingleton<_i491.ConnectivityService>(
      () => _i491.ConnectivityService(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i737.AppAudioPlayerService>(
      () => _i737.AppAudioPlayerService(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i960.LocationPermissionService>(
      () => _i960.LocationPermissionService(),
    );
    gh.lazySingleton<_i847.ProfileRemoteDataSource>(
      () => _i847.ProfileRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i67.AlertRemoteDataSource>(
      () => _i67.AlertRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i757.NotificationRemoteDataSource>(
      () => _i757.NotificationRemoteDataSourceImpl(),
    );
    gh.lazySingleton<_i368.DashboardRemoteDataSource>(
      () => _i368.DashboardRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i481.NotificationLocalDataSource>(
      () => _i481.NotificationLocalDataSourceImpl(),
    );
    gh.lazySingleton<_i669.TrackingRemoteDataSource>(
      () => _i669.TrackingRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i866.AppOnboardingLocalDataSource>(
      () => _i866.AppOnboardingLocalDataSourceImpl(),
    );
    gh.lazySingleton<_i237.FollowerRemoteDataSource>(
      () => _i237.FollowerRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i60.LocationRemoteDataSource>(
      () => _i60.LocationRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i964.MedicineRemoteDataSource>(
      () => _i964.MedicineRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i736.ThemeLocalDataSource>(
      () => _i736.ThemeLocalDataSourceImpl(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i485.CareNetworkRemoteDataSource>(
      () => _i485.CareNetworkRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i693.ConnectivityInterceptor>(
      () => _i693.ConnectivityInterceptor(gh<_i491.ConnectivityService>()),
    );
    gh.lazySingleton<_i706.ConnectivityOverlayCubit>(
      () => _i706.ConnectivityOverlayCubit(gh<_i491.ConnectivityService>()),
    );
    gh.lazySingleton<_i107.AuthRemoteDataSource>(
      () => _i107.AuthRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i1012.PatientRemoteDataSource>(
      () => _i1012.PatientRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i399.MemoryRemoteDataSource>(
      () => _i399.MemoryRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i640.MedicineLogRemoteDataSource>(
      () => _i640.MedicineLogRemoteDataSourceImpl(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i165.PermissionService>(
      () => _i165.PermissionServiceImpl(),
    );
    gh.lazySingleton<_i9.AndroidAlarmPowerService>(
      () => _i9.AndroidAlarmPowerServiceImpl(),
    );
    gh.lazySingleton<_i472.MemoryRepository>(
      () => _i405.MemoryRepositoryImpl(gh<_i399.MemoryRemoteDataSource>()),
    );
    gh.lazySingleton<_i308.DeleteMemoryUseCase>(
      () => _i308.DeleteMemoryUseCase(gh<_i472.MemoryRepository>()),
    );
    gh.lazySingleton<_i748.GetPatientMemoriesUseCase>(
      () => _i748.GetPatientMemoriesUseCase(gh<_i472.MemoryRepository>()),
    );
    gh.lazySingleton<_i445.DashboardRepository>(
      () => _i598.DashboardRepositoryImpl(
        gh<_i368.DashboardRemoteDataSource>(),
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i168.LocationHubDataSource>(
      () => _i168.LocationHubDataSourceImpl(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i1068.NotificationRepository>(
      () => _i362.NotificationRepositoryImpl(
        gh<_i757.NotificationRemoteDataSource>(),
        gh<_i481.NotificationLocalDataSource>(),
      ),
    );
    gh.factory<_i745.AuthInterceptor>(
      () => _i745.AuthInterceptor(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i326.LocationRepository>(
      () => _i856.LocationRepositoryImpl(
        remoteDataSource: gh<_i60.LocationRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i611.ThemeCubit>(
      () => _i611.ThemeCubit(gh<_i736.ThemeLocalDataSource>()),
    );
    gh.lazySingleton<_i787.AuthRepository>(
      () => _i153.AuthRepositoryImpl(
        gh<_i107.AuthRemoteDataSource>(),
        gh<_i558.FlutterSecureStorage>(),
        gh<_i757.NotificationRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i314.FileStorageRepository>(
      () => _i331.FirebaseStorageRepositoryImpl(gh<_i457.FirebaseStorage>()),
    );
    gh.lazySingleton<_i1051.GetDashboardSummary>(
      () => _i1051.GetDashboardSummary(gh<_i445.DashboardRepository>()),
    );
    gh.lazySingleton<_i1031.GetFollowedPatients>(
      () => _i1031.GetFollowedPatients(gh<_i445.DashboardRepository>()),
    );
    gh.lazySingleton<_i894.ProfileRepository>(
      () => _i334.ProfileRepositoryImpl(
        gh<_i847.ProfileRemoteDataSource>(),
        gh<_i314.FileStorageRepository>(),
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i83.CareNetworkRepository>(
      () => _i517.CareNetworkRepositoryImpl(
        gh<_i485.CareNetworkRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i902.LogLocationUseCase>(
      () => _i902.LogLocationUseCase(gh<_i326.LocationRepository>()),
    );
    gh.lazySingleton<_i376.AlertRepository>(
      () => _i54.AlertRepositoryImpl(gh<_i67.AlertRemoteDataSource>()),
    );
    gh.lazySingleton<_i1048.MedicineLogRepository>(
      () => _i370.MedicineLogRepositoryImpl(
        gh<_i640.MedicineLogRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i506.CreateMemoryUseCase>(
      () => _i506.CreateMemoryUseCase(
        gh<_i314.FileStorageRepository>(),
        gh<_i472.MemoryRepository>(),
      ),
    );
    gh.lazySingleton<_i180.AppOnboardingRepository>(
      () => _i662.AppOnboardingRepositoryImpl(
        gh<_i866.AppOnboardingLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i185.MedicineRepository>(
      () => _i600.MedicineRepositoryImpl(
        gh<_i964.MedicineRemoteDataSource>(),
        gh<_i1068.NotificationRepository>(),
      ),
    );
    gh.lazySingleton<_i492.AudioRecordService>(
      () => _i492.AudioRecordServiceImpl(gh<_i737.AppAudioPlayerService>()),
    );
    gh.lazySingleton<_i1019.FollowerRepository>(
      () => _i813.FollowerRepositoryImpl(
        gh<_i237.FollowerRemoteDataSource>(),
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i667.DioClient>(
      () => _i667.DioClient(
        gh<_i361.Dio>(),
        gh<_i745.AuthInterceptor>(),
        gh<_i693.ConnectivityInterceptor>(),
        gh<_i344.LoggingInterceptor>(),
      ),
    );
    gh.factory<_i784.RecordAudioCubit>(
      () => _i784.RecordAudioCubit(
        gh<_i492.AudioRecordService>(),
        gh<_i737.AppAudioPlayerService>(),
        gh<_i165.PermissionService>(),
      ),
    );
    gh.lazySingleton<_i417.GenerateInviteUseCase>(
      () => _i417.GenerateInviteUseCase(gh<_i83.CareNetworkRepository>()),
    );
    gh.lazySingleton<_i240.GetCareTeamUseCase>(
      () => _i240.GetCareTeamUseCase(gh<_i83.CareNetworkRepository>()),
    );
    gh.lazySingleton<_i1027.LeaveTeamUseCase>(
      () => _i1027.LeaveTeamUseCase(gh<_i83.CareNetworkRepository>()),
    );
    gh.lazySingleton<_i477.RemoveTeamMemberUseCase>(
      () => _i477.RemoveTeamMemberUseCase(gh<_i83.CareNetworkRepository>()),
    );
    gh.lazySingleton<_i754.TransferAdminUseCase>(
      () => _i754.TransferAdminUseCase(gh<_i83.CareNetworkRepository>()),
    );
    gh.lazySingleton<_i674.UpdateMemberRelationshipUseCase>(
      () => _i674.UpdateMemberRelationshipUseCase(
        gh<_i83.CareNetworkRepository>(),
      ),
    );
    gh.lazySingleton<_i105.NotificationService>(
      () => _i105.NotificationService(
        gh<_i1068.NotificationRepository>(),
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i586.MediaService>(
      () => _i586.MediaServiceImpl(
        gh<_i183.ImagePicker>(),
        gh<_i184.ImageCropper>(),
        gh<_i611.ThemeCubit>(),
      ),
    );
    gh.lazySingleton<_i418.UpdateMemoryUseCase>(
      () => _i418.UpdateMemoryUseCase(
        gh<_i314.FileStorageRepository>(),
        gh<_i472.MemoryRepository>(),
      ),
    );
    gh.lazySingleton<_i128.ITrackingRepository>(
      () => _i298.TrackingRepositoryImpl(
        gh<_i669.TrackingRemoteDataSource>(),
        gh<_i168.LocationHubDataSource>(),
        gh<_i960.LocationPermissionService>(),
      ),
    );
    gh.lazySingleton<_i868.DeleteAlert>(
      () => _i868.DeleteAlert(gh<_i376.AlertRepository>()),
    );
    gh.lazySingleton<_i397.DeleteAllAlerts>(
      () => _i397.DeleteAllAlerts(gh<_i376.AlertRepository>()),
    );
    gh.lazySingleton<_i833.GetPatientAlerts>(
      () => _i833.GetPatientAlerts(gh<_i376.AlertRepository>()),
    );
    gh.lazySingleton<_i857.MarkAlertAsRead>(
      () => _i857.MarkAlertAsRead(gh<_i376.AlertRepository>()),
    );
    gh.lazySingleton<_i224.MarkAllAlertsAsRead>(
      () => _i224.MarkAllAlertsAsRead(gh<_i376.AlertRepository>()),
    );
    gh.lazySingleton<_i690.TriggerEmergencyAlert>(
      () => _i690.TriggerEmergencyAlert(gh<_i376.AlertRepository>()),
    );
    gh.lazySingleton<_i560.ForgotPasswordUseCase>(
      () => _i560.ForgotPasswordUseCase(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i188.LoginUseCase>(
      () => _i188.LoginUseCase(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i48.LogoutUseCase>(
      () => _i48.LogoutUseCase(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i941.RegisterUseCase>(
      () => _i941.RegisterUseCase(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i474.ResetPasswordUseCase>(
      () => _i474.ResetPasswordUseCase(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i694.VerifyResetCodeUseCase>(
      () => _i694.VerifyResetCodeUseCase(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i233.PatientRepository>(
      () => _i814.PatientRepositoryImpl(gh<_i1012.PatientRemoteDataSource>()),
    );
    gh.factory<_i570.DisconnectTrackingUseCase>(
      () => _i570.DisconnectTrackingUseCase(gh<_i128.ITrackingRepository>()),
    );
    gh.factory<_i212.GetFollowerLocationStreamUseCase>(
      () => _i212.GetFollowerLocationStreamUseCase(
        gh<_i128.ITrackingRepository>(),
      ),
    );
    gh.factory<_i701.LoadTrackedPatientsUseCase>(
      () => _i701.LoadTrackedPatientsUseCase(gh<_i128.ITrackingRepository>()),
    );
    gh.factory<_i651.RemoveSafeZoneUseCase>(
      () => _i651.RemoveSafeZoneUseCase(gh<_i128.ITrackingRepository>()),
    );
    gh.factory<_i61.SetSafeZoneUseCase>(
      () => _i61.SetSafeZoneUseCase(gh<_i128.ITrackingRepository>()),
    );
    gh.factory<_i269.WatchTrackedPatientsUseCase>(
      () => _i269.WatchTrackedPatientsUseCase(gh<_i128.ITrackingRepository>()),
    );
    gh.lazySingleton<_i647.GetPatientDashboardUseCase>(
      () => _i647.GetPatientDashboardUseCase(gh<_i233.PatientRepository>()),
    );
    gh.lazySingleton<_i702.AcceptInviteUseCase>(
      () => _i702.AcceptInviteUseCase(gh<_i1019.FollowerRepository>()),
    );
    gh.lazySingleton<_i411.CheckHasAdminUseCase>(
      () => _i411.CheckHasAdminUseCase(gh<_i1019.FollowerRepository>()),
    );
    gh.lazySingleton<_i470.GenerateInviteUseCase>(
      () => _i470.GenerateInviteUseCase(gh<_i1019.FollowerRepository>()),
    );
    gh.factory<_i454.CaregiverSetupBloc>(
      () => _i454.CaregiverSetupBloc(
        gh<_i702.AcceptInviteUseCase>(),
        gh<_i1031.GetFollowedPatients>(),
      ),
    );
    gh.lazySingleton<_i788.GetDailyLogsUseCase>(
      () => _i788.GetDailyLogsUseCase(gh<_i1048.MedicineLogRepository>()),
    );
    gh.lazySingleton<_i670.MarkMedicineAsTakenUseCase>(
      () =>
          _i670.MarkMedicineAsTakenUseCase(gh<_i1048.MedicineLogRepository>()),
    );
    gh.factory<_i104.ForgotPasswordCubit>(
      () => _i104.ForgotPasswordCubit(
        gh<_i560.ForgotPasswordUseCase>(),
        gh<_i694.VerifyResetCodeUseCase>(),
        gh<_i474.ResetPasswordUseCase>(),
      ),
    );
    gh.lazySingleton<_i55.AddProfilePictureUseCase>(
      () => _i55.AddProfilePictureUseCase(gh<_i894.ProfileRepository>()),
    );
    gh.lazySingleton<_i514.RemoveProfilePictureUseCase>(
      () => _i514.RemoveProfilePictureUseCase(gh<_i894.ProfileRepository>()),
    );
    gh.lazySingleton<_i478.UpdateProfileUseCase>(
      () => _i478.UpdateProfileUseCase(gh<_i894.ProfileRepository>()),
    );
    gh.factory<_i759.RegisterCubit>(
      () => _i759.RegisterCubit(
        gh<_i586.MediaService>(),
        gh<_i165.PermissionService>(),
        gh<_i314.FileStorageRepository>(),
      ),
    );
    gh.factory<_i844.DashboardBloc>(
      () => _i844.DashboardBloc(
        getFollowedPatients: gh<_i1031.GetFollowedPatients>(),
        getDashboardSummary: gh<_i1051.GetDashboardSummary>(),
        dashboardRepository: gh<_i445.DashboardRepository>(),
        careNetworkRepository: gh<_i83.CareNetworkRepository>(),
        followerRepository: gh<_i1019.FollowerRepository>(),
        medicineRepository: gh<_i185.MedicineRepository>(),
        alertRepository: gh<_i376.AlertRepository>(),
        notificationService: gh<_i105.NotificationService>(),
        locationHubDataSource: gh<_i168.LocationHubDataSource>(),
      ),
    );
    gh.lazySingleton<_i261.PermissionOverlayRepository>(
      () => _i723.PermissionOverlayRepositoryImpl(
        gh<_i960.LocationPermissionService>(),
        gh<_i1068.NotificationRepository>(),
        gh<_i105.NotificationService>(),
        gh<_i9.AndroidAlarmPowerService>(),
      ),
    );
    gh.factory<_i304.CheckRequiredPermissionsUseCase>(
      () => _i304.CheckRequiredPermissionsUseCase(
        gh<_i261.PermissionOverlayRepository>(),
      ),
    );
    gh.factory<_i351.OpenPermissionSettingsUseCase>(
      () => _i351.OpenPermissionSettingsUseCase(
        gh<_i261.PermissionOverlayRepository>(),
      ),
    );
    gh.factory<_i431.RequestRequiredPermissionUseCase>(
      () => _i431.RequestRequiredPermissionUseCase(
        gh<_i261.PermissionOverlayRepository>(),
      ),
    );
    gh.factory<_i462.CheckOnboardingStatusUseCase>(
      () => _i462.CheckOnboardingStatusUseCase(
        gh<_i180.AppOnboardingRepository>(),
      ),
    );
    gh.factory<_i360.CompleteOnboardingUseCase>(
      () =>
          _i360.CompleteOnboardingUseCase(gh<_i180.AppOnboardingRepository>()),
    );
    gh.factory<_i490.PatientDashboardBloc>(
      () => _i490.PatientDashboardBloc(
        gh<_i647.GetPatientDashboardUseCase>(),
        gh<_i670.MarkMedicineAsTakenUseCase>(),
        gh<_i690.TriggerEmergencyAlert>(),
      ),
    );
    gh.factory<_i86.TrackerMapBloc>(
      () => _i86.TrackerMapBloc(
        gh<_i269.WatchTrackedPatientsUseCase>(),
        gh<_i701.LoadTrackedPatientsUseCase>(),
        gh<_i570.DisconnectTrackingUseCase>(),
        gh<_i61.SetSafeZoneUseCase>(),
        gh<_i651.RemoveSafeZoneUseCase>(),
        gh<_i212.GetFollowerLocationStreamUseCase>(),
        gh<_i83.CareNetworkRepository>(),
      ),
    );
    gh.factory<_i426.MemoryBloc>(
      () => _i426.MemoryBloc(
        gh<_i748.GetPatientMemoriesUseCase>(),
        gh<_i308.DeleteMemoryUseCase>(),
        gh<_i506.CreateMemoryUseCase>(),
        gh<_i418.UpdateMemoryUseCase>(),
        gh<_i737.AppAudioPlayerService>(),
      ),
    );
    gh.lazySingleton<_i671.AddMedicineUseCase>(
      () => _i671.AddMedicineUseCase(gh<_i185.MedicineRepository>()),
    );
    gh.lazySingleton<_i886.DeleteMedicineUseCase>(
      () => _i886.DeleteMedicineUseCase(gh<_i185.MedicineRepository>()),
    );
    gh.lazySingleton<_i947.GetMedicineByIdUseCase>(
      () => _i947.GetMedicineByIdUseCase(gh<_i185.MedicineRepository>()),
    );
    gh.lazySingleton<_i660.GetMedicinesUseCase>(
      () => _i660.GetMedicinesUseCase(gh<_i185.MedicineRepository>()),
    );
    gh.lazySingleton<_i310.UpdateMedicineUseCase>(
      () => _i310.UpdateMedicineUseCase(gh<_i185.MedicineRepository>()),
    );
    gh.factory<_i1015.MedicineBloc>(
      () => _i1015.MedicineBloc(
        getDailyLogsUseCase: gh<_i788.GetDailyLogsUseCase>(),
        getMedicinesUseCase: gh<_i660.GetMedicinesUseCase>(),
        getMedicineByIdUseCase: gh<_i947.GetMedicineByIdUseCase>(),
        addMedicine: gh<_i671.AddMedicineUseCase>(),
        updateMedicine: gh<_i310.UpdateMedicineUseCase>(),
        deleteMedicine: gh<_i886.DeleteMedicineUseCase>(),
        markMedicineAsTaken: gh<_i670.MarkMedicineAsTakenUseCase>(),
      ),
    );
    gh.factory<_i181.AlertBloc>(
      () => _i181.AlertBloc(
        getPatientAlerts: gh<_i833.GetPatientAlerts>(),
        markAlertAsRead: gh<_i857.MarkAlertAsRead>(),
        markAllAlertsAsRead: gh<_i224.MarkAllAlertsAsRead>(),
        deleteAlert: gh<_i868.DeleteAlert>(),
        deleteAllAlerts: gh<_i397.DeleteAllAlerts>(),
        notificationService: gh<_i105.NotificationService>(),
      ),
    );
    gh.factory<_i410.CreatePostCubit>(
      () => _i410.CreatePostCubit(
        gh<_i165.PermissionService>(),
        gh<_i586.MediaService>(),
      ),
    );
    gh.lazySingleton<_i797.AuthBloc>(
      () => _i797.AuthBloc(
        gh<_i188.LoginUseCase>(),
        gh<_i941.RegisterUseCase>(),
        gh<_i48.LogoutUseCase>(),
        gh<_i787.AuthRepository>(),
        gh<_i1031.GetFollowedPatients>(),
        gh<_i411.CheckHasAdminUseCase>(),
        gh<_i491.ConnectivityService>(),
      ),
    );
    gh.factory<_i1069.PatientSetupBloc>(
      () => _i1069.PatientSetupBloc(
        gh<_i411.CheckHasAdminUseCase>(),
        gh<_i470.GenerateInviteUseCase>(),
      ),
    );
    gh.factory<_i100.CareNetworkBloc>(
      () => _i100.CareNetworkBloc(
        getCareTeamUseCase: gh<_i240.GetCareTeamUseCase>(),
        generateInviteUseCase: gh<_i417.GenerateInviteUseCase>(),
        removeTeamMemberUseCase: gh<_i477.RemoveTeamMemberUseCase>(),
        leaveTeamUseCase: gh<_i1027.LeaveTeamUseCase>(),
        acceptInviteUseCase: gh<_i702.AcceptInviteUseCase>(),
        transferAdminUseCase: gh<_i754.TransferAdminUseCase>(),
        updateMemberRelationshipUseCase:
            gh<_i674.UpdateMemberRelationshipUseCase>(),
      ),
    );
    gh.factoryParam<_i429.AppOnboardingCubit, int?, dynamic>(
      (totalPages, _) => _i429.AppOnboardingCubit(
        gh<_i360.CompleteOnboardingUseCase>(),
        totalPages: totalPages,
      ),
    );
    gh.lazySingleton<_i920.PermissionOverlayCubit>(
      () => _i920.PermissionOverlayCubit(
        gh<_i304.CheckRequiredPermissionsUseCase>(),
        gh<_i431.RequestRequiredPermissionUseCase>(),
        gh<_i351.OpenPermissionSettingsUseCase>(),
        gh<_i261.PermissionOverlayRepository>(),
        gh<_i105.NotificationService>(),
      ),
    );
    gh.factory<_i469.ProfileBloc>(
      () => _i469.ProfileBloc(
        gh<_i55.AddProfilePictureUseCase>(),
        gh<_i514.RemoveProfilePictureUseCase>(),
        gh<_i478.UpdateProfileUseCase>(),
        gh<_i586.MediaService>(),
        gh<_i165.PermissionService>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
