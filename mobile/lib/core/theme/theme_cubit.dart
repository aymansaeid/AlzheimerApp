import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';

import 'theme_local_data_source.dart';

@lazySingleton
class ThemeCubit extends Cubit<ThemeMode> {
  final ThemeLocalDataSource _localDataSource;

  ThemeCubit(this._localDataSource)
    : super(_localDataSource.getSavedThemeMode());

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    emit(mode);
    await _localDataSource.saveThemeMode(mode);
  }
}
