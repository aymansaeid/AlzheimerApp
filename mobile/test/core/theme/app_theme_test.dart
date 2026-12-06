import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('lightTheme configures light brightness, AppColors, and component themes', () {
      final theme = AppTheme.lightTheme;

      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.primaryColor, theme.colorScheme.primary);
      expect(theme.appColors, AppColors.light);
      expect(theme.elevatedButtonTheme.style, isNotNull);
      expect(theme.outlinedButtonTheme.style, isNotNull);
      expect(theme.textButtonTheme.style, isNotNull);
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
    });

    test('darkTheme configures dark brightness, AppColors, and component themes', () {
      final theme = AppTheme.darkTheme;

      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.primaryColor, theme.colorScheme.primary);
      expect(theme.appColors, AppColors.dark);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF111615));
      expect(theme.elevatedButtonTheme.style, isNotNull);
      expect(theme.outlinedButtonTheme.style, isNotNull);
      expect(theme.textButtonTheme.style, isNotNull);
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
    });

    test('systemOverlayStyleFor matches brightness', () {
      final lightOverlay = AppTheme.systemOverlayStyleFor(Brightness.light);
      final darkOverlay = AppTheme.systemOverlayStyleFor(Brightness.dark);

      expect(lightOverlay.statusBarIconBrightness, Brightness.dark);
      expect(darkOverlay.statusBarIconBrightness, Brightness.light);
    });
  });
}
