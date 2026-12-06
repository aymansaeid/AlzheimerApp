import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/theme/theme_cubit.dart';
import 'package:mobile/core/theme/theme_local_data_source.dart';
import 'package:mobile/features/profile/presentation/widgets/theme_mode_selector_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ThemeModeSelectorSheet renders 3 options and updates ThemeCubit', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cubit = ThemeCubit(ThemeLocalDataSourceImpl(prefs));

    await tester.pumpWidget(
      BlocProvider<ThemeCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => showThemeModeSelectorSheet(context),
                  child: const Text('Tema'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Tema'));
    await tester.pumpAndSettle();

    expect(find.text('Görünüm Teması'), findsOneWidget);
    expect(find.text('Sistem'), findsOneWidget);
    expect(find.text('Açık'), findsOneWidget);
    expect(find.text('Koyu'), findsOneWidget);

    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();

    expect(cubit.state, ThemeMode.dark);
    expect(prefs.getString('app_theme_mode'), 'dark');

    await cubit.close();
  });
}
