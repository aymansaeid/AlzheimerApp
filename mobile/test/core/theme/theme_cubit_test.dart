import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/theme_cubit.dart';
import 'package:mobile/core/theme/theme_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ThemeCubit & ThemeLocalDataSource', () {
    test('defaults to ThemeMode.system when no preference is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final dataSource = ThemeLocalDataSourceImpl(prefs);
      final cubit = ThemeCubit(dataSource);

      expect(cubit.state, ThemeMode.system);
      await cubit.close();
    });

    test('persists and restores dark, light, and system modes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final dataSource = ThemeLocalDataSourceImpl(prefs);
      final cubit = ThemeCubit(dataSource);

      await cubit.setThemeMode(ThemeMode.dark);
      expect(cubit.state, ThemeMode.dark);
      expect(prefs.getString('app_theme_mode'), 'dark');

      final restoredDarkCubit = ThemeCubit(ThemeLocalDataSourceImpl(prefs));
      expect(restoredDarkCubit.state, ThemeMode.dark);
      await restoredDarkCubit.close();

      await cubit.setThemeMode(ThemeMode.light);
      expect(cubit.state, ThemeMode.light);
      expect(prefs.getString('app_theme_mode'), 'light');

      final restoredLightCubit = ThemeCubit(ThemeLocalDataSourceImpl(prefs));
      expect(restoredLightCubit.state, ThemeMode.light);
      await restoredLightCubit.close();

      await cubit.setThemeMode(ThemeMode.system);
      expect(cubit.state, ThemeMode.system);
      expect(prefs.getString('app_theme_mode'), 'system');

      await cubit.close();
    });
  });
}
