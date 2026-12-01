import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

abstract class AppOnboardingLocalDataSource {
  Future<bool> isCompleted();

  Future<void> markCompleted();
}

@LazySingleton(as: AppOnboardingLocalDataSource)
class AppOnboardingLocalDataSourceImpl implements AppOnboardingLocalDataSource {
  static const String _flagFileName = 'app_onboarding_completed.flag';

  AppOnboardingLocalDataSourceImpl();

  Future<File> _getFlagFile() async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}${Platform.pathSeparator}$_flagFileName');
  }

  @override
  Future<bool> isCompleted() async {
    try {
      final file = await _getFlagFile();
      return await file.exists();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markCompleted() async {
    try {
      final file = await _getFlagFile();
      if (!await file.parent.exists()) {
        await file.parent.create(recursive: true);
      }
      await file.writeAsString('completed', flush: true);
    } catch (_) {
      // Ignore filesystem write failures so onboarding navigation isn't blocked.
    }
  }
}
