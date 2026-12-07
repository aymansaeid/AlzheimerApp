import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/system_theme_builder.dart';
import 'package:mobile/core/theme/theme_cubit.dart';
import 'package:mobile/core/theme/theme_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'ThemeModeAppBuilder switches light/dark live when OS brightness changes in ThemeMode.system',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(ThemeLocalDataSourceImpl(prefs));

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(() {
        tester.platformDispatcher.clearPlatformBrightnessTestValue();
      });

      await tester.pumpWidget(
        BlocProvider<ThemeCubit>.value(
          value: cubit,
          child: ThemeModeAppBuilder(
            builder: (context, effectiveThemeMode) {
              return MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: effectiveThemeMode,
                home: Scaffold(
                  body: Builder(
                    builder: (context) => Text(
                      Theme.of(context).brightness == Brightness.dark
                          ? 'DARK'
                          : 'LIGHT',
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('LIGHT'), findsOneWidget);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(find.text('DARK'), findsOneWidget);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(find.text('LIGHT'), findsOneWidget);

      await cubit.close();
    },
  );
}
