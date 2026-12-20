import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic color tokens exposed via [ThemeExtension] for light and dark themes.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color successBorder;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color warningBorder;

  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;
  final Color infoBorder;

  final Color danger;
  final Color onDanger;
  final Color dangerContainer;
  final Color onDangerContainer;
  final Color dangerBorder;

  final Color recording;
  final Color onRecording;

  final Color overlayScrim;
  final Color overlaySurface;
  final Color onOverlay;
  final Color onOverlayMuted;

  final Color softShadow;
  final Color mediaPlaceholder;
  final Color mediaPlaceholderIcon;

  final List<Color> avatarCardTints;

  const AppColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.successBorder,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.warningBorder,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.infoBorder,
    required this.danger,
    required this.onDanger,
    required this.dangerContainer,
    required this.onDangerContainer,
    required this.dangerBorder,
    required this.recording,
    required this.onRecording,
    required this.overlayScrim,
    required this.overlaySurface,
    required this.onOverlay,
    required this.onOverlayMuted,
    required this.softShadow,
    required this.mediaPlaceholder,
    required this.mediaPlaceholderIcon,
    required this.avatarCardTints,
  });

  static const AppColors light = AppColors(
    success: Color(0xFF1F8A5B),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFE6F6EE),
    onSuccessContainer: Color(0xFF104D32),
    successBorder: Color(0xFFA7DFC4),
    warning: Color(0xFFD97706),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFFF4E5),
    onWarningContainer: Color(0xFF7C3A03),
    warningBorder: Color(0xFFFCD39D),
    info: Color(0xFF2563EB),
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFE8F0FE),
    onInfoContainer: Color(0xFF173A8C),
    infoBorder: Color(0xFFB5CEFB),
    danger: Color(0xFFD32F2F),
    onDanger: Color(0xFFFFFFFF),
    dangerContainer: Color(0xFFFDECEC),
    onDangerContainer: Color(0xFF7F1D1D),
    dangerBorder: Color(0xFFF5B7B7),
    recording: Color(0xFFD32F2F),
    onRecording: Color(0xFFFFFFFF),
    overlayScrim: Color(0xD9000000),
    overlaySurface: Color(0x8C000000),
    onOverlay: Color(0xFFFFFFFF),
    onOverlayMuted: Color(0xB3FFFFFF),
    softShadow: Color(0x1F000000),
    mediaPlaceholder: Color(0xFFECEFEF),
    mediaPlaceholderIcon: Color(0xFF9EA7A4),
    avatarCardTints: [
      Color(0xFFE1F5EE),
      Color(0xFFE6F1FB),
      Color(0xFFFAECE7),
      Color(0xFFFAEEDA),
    ],
  );

  static const AppColors dark = AppColors(
    success: Color(0xFF43D192),
    onSuccess: Color(0xFF052416),
    successContainer: Color(0xFF133A29),
    onSuccessContainer: Color(0xFFB4F5D5),
    successBorder: Color(0xFF256649),
    warning: Color(0xFFF5A623),
    onWarning: Color(0xFF291600),
    warningContainer: Color(0xFF3B280D),
    onWarningContainer: Color(0xFFFFE0B0),
    warningBorder: Color(0xFF704A14),
    info: Color(0xFF60A5FA),
    onInfo: Color(0xFF081E42),
    infoContainer: Color(0xFF162C4F),
    onInfoContainer: Color(0xFFCFE3FF),
    infoBorder: Color(0xFF2C528E),
    danger: Color(0xFFF87171),
    onDanger: Color(0xFF2D0707),
    dangerContainer: Color(0xFF471818),
    onDangerContainer: Color(0xFFFFD5D5),
    dangerBorder: Color(0xFF8A2E2E),
    recording: Color(0xFFF87171),
    onRecording: Color(0xFF2D0707),
    overlayScrim: Color(0xD9000000),
    overlaySurface: Color(0x8C000000),
    onOverlay: Color(0xFFFFFFFF),
    onOverlayMuted: Color(0xB3FFFFFF),
    softShadow: Color(0x4D000000),
    mediaPlaceholder: Color(0xFF232C29),
    mediaPlaceholderIcon: Color(0xFF6F807A),
    avatarCardTints: [
      Color(0xFF18352C),
      Color(0xFF192B3D),
      Color(0xFF3A221B),
      Color(0xFF382C18),
    ],
  );

  @override
  AppColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? successBorder,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? warningBorder,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? infoBorder,
    Color? danger,
    Color? onDanger,
    Color? dangerContainer,
    Color? onDangerContainer,
    Color? dangerBorder,
    Color? recording,
    Color? onRecording,
    Color? overlayScrim,
    Color? overlaySurface,
    Color? onOverlay,
    Color? onOverlayMuted,
    Color? softShadow,
    Color? mediaPlaceholder,
    Color? mediaPlaceholderIcon,
    List<Color>? avatarCardTints,
  }) {
    return AppColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      successBorder: successBorder ?? this.successBorder,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      warningBorder: warningBorder ?? this.warningBorder,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
      infoBorder: infoBorder ?? this.infoBorder,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      onDangerContainer: onDangerContainer ?? this.onDangerContainer,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      recording: recording ?? this.recording,
      onRecording: onRecording ?? this.onRecording,
      overlayScrim: overlayScrim ?? this.overlayScrim,
      overlaySurface: overlaySurface ?? this.overlaySurface,
      onOverlay: onOverlay ?? this.onOverlay,
      onOverlayMuted: onOverlayMuted ?? this.onOverlayMuted,
      softShadow: softShadow ?? this.softShadow,
      mediaPlaceholder: mediaPlaceholder ?? this.mediaPlaceholder,
      mediaPlaceholderIcon: mediaPlaceholderIcon ?? this.mediaPlaceholderIcon,
      avatarCardTints: avatarCardTints ?? this.avatarCardTints,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    final tintCount = avatarCardTints.length < other.avatarCardTints.length
        ? avatarCardTints.length
        : other.avatarCardTints.length;
    return AppColors(
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t) ??
          successContainer,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t) ??
          onSuccessContainer,
      successBorder:
          Color.lerp(successBorder, other.successBorder, t) ?? successBorder,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t) ??
          warningContainer,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t) ??
          onWarningContainer,
      warningBorder:
          Color.lerp(warningBorder, other.warningBorder, t) ?? warningBorder,
      info: Color.lerp(info, other.info, t) ?? info,
      onInfo: Color.lerp(onInfo, other.onInfo, t) ?? onInfo,
      infoContainer:
          Color.lerp(infoContainer, other.infoContainer, t) ?? infoContainer,
      onInfoContainer:
          Color.lerp(onInfoContainer, other.onInfoContainer, t) ??
          onInfoContainer,
      infoBorder: Color.lerp(infoBorder, other.infoBorder, t) ?? infoBorder,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      onDanger: Color.lerp(onDanger, other.onDanger, t) ?? onDanger,
      dangerContainer:
          Color.lerp(dangerContainer, other.dangerContainer, t) ??
          dangerContainer,
      onDangerContainer:
          Color.lerp(onDangerContainer, other.onDangerContainer, t) ??
          onDangerContainer,
      dangerBorder:
          Color.lerp(dangerBorder, other.dangerBorder, t) ?? dangerBorder,
      recording: Color.lerp(recording, other.recording, t) ?? recording,
      onRecording: Color.lerp(onRecording, other.onRecording, t) ?? onRecording,
      overlayScrim:
          Color.lerp(overlayScrim, other.overlayScrim, t) ?? overlayScrim,
      overlaySurface:
          Color.lerp(overlaySurface, other.overlaySurface, t) ?? overlaySurface,
      onOverlay: Color.lerp(onOverlay, other.onOverlay, t) ?? onOverlay,
      onOverlayMuted:
          Color.lerp(onOverlayMuted, other.onOverlayMuted, t) ?? onOverlayMuted,
      softShadow: Color.lerp(softShadow, other.softShadow, t) ?? softShadow,
      mediaPlaceholder:
          Color.lerp(mediaPlaceholder, other.mediaPlaceholder, t) ??
          mediaPlaceholder,
      mediaPlaceholderIcon:
          Color.lerp(mediaPlaceholderIcon, other.mediaPlaceholderIcon, t) ??
          mediaPlaceholderIcon,
      avatarCardTints: List<Color>.generate(
        tintCount,
        (i) =>
            Color.lerp(avatarCardTints[i], other.avatarCardTints[i], t) ??
            avatarCardTints[i],
      ),
    );
  }
}

extension AppThemeColorsX on ThemeData {
  AppColors get appColors =>
      extension<AppColors>() ??
      (brightness == Brightness.dark ? AppColors.dark : AppColors.light);
}

class AppTheme {
  // Light palette tokens
  static const _lightPrimary = Color(0xFF1D9E75);
  static const _lightSecondary = Color(0xFF5DCAA5);
  static const _lightError = Color(0xFFD85A30);
  static const _lightBackground = Color(0xFFFAFAFA);
  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightOnSurface = Color(0xFF1A1A1A);
  static const _lightOnSurfaceVariant = Color(0xFF333333);
  static const _lightOutline = Color(0xFF8C8A82);
  static const _lightOutlineVariant = Color(0xFFD3D1C7);

  static const ColorScheme _lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: _lightPrimary,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD7F2E8),
    onPrimaryContainer: Color(0xFF073A2A),
    secondary: _lightSecondary,
    onSecondary: Color(0xFF06291D),
    secondaryContainer: Color(0xFFE2F5EE),
    onSecondaryContainer: Color(0xFF124232),
    error: _lightError,
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDEAE3),
    onErrorContainer: Color(0xFF5C1E0B),
    surface: _lightSurface,
    onSurface: _lightOnSurface,
    onSurfaceVariant: _lightOnSurfaceVariant,
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF5F7F6),
    surfaceContainer: Color(0xFFEEF1F0),
    surfaceContainerHigh: Color(0xFFE7ECEA),
    surfaceContainerHighest: Color(0xFFE0E6E4),
    outline: _lightOutline,
    outlineVariant: _lightOutlineVariant,
  );

  // Dark palette tokens (Soft Charcoal + Subtle Teal Undertone)
  static const _darkBackground = Color(0xFF111615);

  static const ColorScheme _darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF38C698),
    onPrimary: Color(0xFF062017),
    primaryContainer: Color(0xFF124837),
    onPrimaryContainer: Color(0xFFA9F0D6),
    secondary: Color(0xFF6AD8B3),
    onSecondary: Color(0xFF07241B),
    secondaryContainer: Color(0xFF1B3B31),
    onSecondaryContainer: Color(0xFFC2F2E1),
    error: Color(0xFFF07A54),
    onError: Color(0xFF2B0D03),
    errorContainer: Color(0xFF4A1F13),
    onErrorContainer: Color(0xFFFFD6C9),
    surface: Color(0xFF1A211F),
    onSurface: Color(0xFFF1F5F3),
    onSurfaceVariant: Color(0xFFB8C5C0),
    surfaceContainerLowest: Color(0xFF0E1312),
    surfaceContainerLow: Color(0xFF151B19),
    surfaceContainer: Color(0xFF1E2624),
    surfaceContainerHigh: Color(0xFF242E2B),
    surfaceContainerHighest: Color(0xFF2C3734),
    outline: Color(0xFF52635D),
    outlineVariant: Color(0xFF2E3A36),
  );

  static final ThemeData lightTheme = _buildTheme(
    colorScheme: _lightColorScheme,
    scaffoldBackgroundColor: _lightBackground,
    appColors: AppColors.light,
  );

  static final ThemeData darkTheme = _buildTheme(
    colorScheme: _darkColorScheme,
    scaffoldBackgroundColor: _darkBackground,
    appColors: AppColors.dark,
  );

  static SystemUiOverlayStyle systemOverlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required AppColors appColors,
  }) {
    final textTheme = TextTheme(
      displayLarge: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.bold,
        color: colorScheme.onSurface,
        height: 1.2,
      ),
      displayMedium: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.bold,
        color: colorScheme.onSurface,
        height: 1.2,
      ),
      displaySmall: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.bold,
        color: colorScheme.onSurface,
        height: 1.2,
      ),
      headlineLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurfaceVariant,
      ),
      bodySmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: colorScheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: colorScheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurfaceVariant,
      ),
    );

    final baseInputBorder = OutlineInputBorder(
      borderRadius: AppRadius.lg,
      borderSide: BorderSide(color: colorScheme.outlineVariant),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      primaryColor: colorScheme.primary,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: systemOverlayStyleFor(colorScheme.brightness),
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
        ),
        iconTheme: IconThemeData(color: colorScheme.onSurface, size: 26),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          disabledBackgroundColor: colorScheme.surfaceContainerHighest,
          disabledForegroundColor:
              colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          minimumSize: const Size(64, 56),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: colorScheme.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          minimumSize: const Size(64, 56),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          disabledBackgroundColor: colorScheme.surfaceContainerHighest,
          disabledForegroundColor:
              colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          minimumSize: const Size(64, 52),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: colorScheme.onSurface,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
        ),
        prefixIconColor: colorScheme.primary,
        suffixIconColor: colorScheme.onSurfaceVariant,
        border: baseInputBorder,
        enabledBorder: baseInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xl,
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: colorScheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.md,
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 28,
            color: isSelected
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
        labelStyle: textTheme.labelMedium,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.md),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.primary,
        textColor: colorScheme.onSurface,
        subtitleTextStyle: textTheme.bodySmall,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: colorScheme.surfaceContainerHighest,
        thumbColor: colorScheme.primary,
        overlayColor: colorScheme.primary.withValues(alpha: 0.16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHighest,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: colorScheme.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
      ),
      extensions: [appColors],
    );
  }
}

/// Centralized button style presets built on top of [AppTheme] defaults.
class AppButtonStyles {
  static ButtonStyle destructiveElevated(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ElevatedButton.styleFrom(
      backgroundColor: colorScheme.error,
      foregroundColor: colorScheme.onError,
    );
  }

  static ButtonStyle dangerElevated(BuildContext context) {
    final appColors = Theme.of(context).appColors;
    return ElevatedButton.styleFrom(
      backgroundColor: appColors.danger,
      foregroundColor: appColors.onDanger,
    );
  }

  static ButtonStyle destructiveOutlined(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return OutlinedButton.styleFrom(
      foregroundColor: colorScheme.error,
      side: BorderSide(color: colorScheme.error, width: 1.5),
    );
  }

  static ButtonStyle squareDestructiveOutlined(BuildContext context) {
    final appColors = Theme.of(context).appColors;
    return OutlinedButton.styleFrom(
      foregroundColor: appColors.danger,
      side: BorderSide(
        color: appColors.danger.withValues(alpha: 0.55),
        width: 1.5,
      ),
      minimumSize: const Size(AppSizes.buttonHeight, AppSizes.buttonHeight),
      fixedSize: const Size(AppSizes.buttonHeight, AppSizes.buttonHeight),
      padding: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
    );
  }

  static ButtonStyle destructiveText(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return TextButton.styleFrom(
      foregroundColor: colorScheme.error,
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }

  static ButtonStyle successElevated(BuildContext context) {
    final appColors = Theme.of(context).appColors;
    return ElevatedButton.styleFrom(
      backgroundColor: appColors.success,
      foregroundColor: appColors.onSuccess,
    );
  }

  static ButtonStyle accentElevated(
    BuildContext context, {
    required Color backgroundColor,
    required Color foregroundColor,
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
    );
  }

  static ButtonStyle compactElevated(
    BuildContext context, {
    Color? backgroundColor,
    Color? foregroundColor,
    EdgeInsetsGeometry? padding,
    Size? minimumSize,
    BorderRadiusGeometry borderRadius = AppRadius.md,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor ?? colorScheme.primary,
      foregroundColor: foregroundColor ?? colorScheme.onPrimary,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      minimumSize: minimumSize ?? const Size(0, 40),
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      elevation: 0,
    );
  }

  static ButtonStyle compactOutlined(
    BuildContext context, {
    Color? foregroundColor,
    Color? borderColor,
    EdgeInsetsGeometry? padding,
    Size? minimumSize,
    BorderRadiusGeometry borderRadius = AppRadius.md,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final fg = foregroundColor ?? colorScheme.primary;
    return OutlinedButton.styleFrom(
      foregroundColor: fg,
      side: BorderSide(color: borderColor ?? fg.withValues(alpha: 0.45)),
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      minimumSize: minimumSize ?? const Size(0, 40),
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
  }

  static ButtonStyle patientActionElevated(
    BuildContext context, {
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor ?? colorScheme.primary,
      foregroundColor: foregroundColor ?? colorScheme.onPrimary,
      minimumSize: const Size(0, AppSizes.patientActionHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
      textStyle: theme.textTheme.labelLarge,
      elevation: 0,
    );
  }

  static ButtonStyle callActionElevated(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.appColors;
    return ElevatedButton.styleFrom(
      backgroundColor: appColors.success,
      foregroundColor: appColors.onSuccess,
      minimumSize: const Size(double.infinity, AppSizes.patientActionHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      textStyle: theme.textTheme.labelLarge,
      elevation: 0,
    );
  }

  static ButtonStyle compactText(BuildContext context) {
    final theme = Theme.of(context);
    return TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: theme.textTheme.labelMedium,
    );
  }

  static ButtonStyle pillTintedText(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return TextButton.styleFrom(
      foregroundColor: colorScheme.primary,
      backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
      textStyle: theme.textTheme.labelMedium,
    );
  }

  static ButtonStyle stadiumPrimaryElevated(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ElevatedButton.styleFrom(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      elevation: 4,
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: 10,
      ),
      shape: const StadiumBorder(),
      textStyle: theme.textTheme.labelLarge,
    );
  }

  static ButtonStyle mediumElevated(
    BuildContext context, {
    Color? backgroundColor,
    Color? foregroundColor,
    BorderRadiusGeometry borderRadius = AppRadius.md,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor ?? colorScheme.primary,
      foregroundColor: foregroundColor ?? colorScheme.onPrimary,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.md,
      ),
      minimumSize: const Size(0, 46),
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      textStyle: theme.textTheme.labelLarge,
      elevation: 0,
    );
  }

  static ButtonStyle mediumOutlined(
    BuildContext context, {
    Color? foregroundColor,
    Color? borderColor,
    BorderRadiusGeometry borderRadius = AppRadius.md,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fg = foregroundColor ?? colorScheme.primary;
    return OutlinedButton.styleFrom(
      foregroundColor: fg,
      side: BorderSide(color: borderColor ?? fg.withValues(alpha: 0.45)),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.md,
      ),
      minimumSize: const Size(0, 46),
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      textStyle: theme.textTheme.labelLarge,
    );
  }

  static ButtonStyle subtleText(
    BuildContext context, {
    Color? foregroundColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return TextButton.styleFrom(
      foregroundColor: foregroundColor ?? colorScheme.onSurfaceVariant,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      textStyle: theme.textTheme.labelLarge,
    );
  }
}

class AppCardStyles {
  static RoundedRectangleBorder surfaceShape(
    BuildContext context, {
    Color? borderColor,
    double borderWidth = 1.0,
    BorderRadiusGeometry borderRadius = AppRadius.xl,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return RoundedRectangleBorder(
      borderRadius: borderRadius,
      side: BorderSide(
        color: borderColor ?? colorScheme.outlineVariant.withValues(alpha: 0.7),
        width: borderWidth,
      ),
    );
  }
}

class AppTextStyles {
  static TextStyle? orientationDate(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w700,
    );
  }

  static TextStyle? cardTitle(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.bold,
      color: color ?? theme.colorScheme.onSurface,
    );
  }

  static TextStyle? cardSubtitle(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.bodySmall?.copyWith(
      color: color ?? theme.colorScheme.onSurfaceVariant,
    );
  }

  static TextStyle? postBody(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurface,
      height: 1.45,
    );
  }

  static TextStyle? badgeLabel(BuildContext context, {required Color color}) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall?.copyWith(
      color: color,
      fontWeight: FontWeight.w700,
    );
  }

  static TextStyle? timePill(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.labelMedium?.copyWith(
      color: color ?? theme.colorScheme.primary,
      fontWeight: FontWeight.bold,
    );
  }

  static TextStyle? metaCaption(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
  }

  static TextStyle? microBadge(
    BuildContext context, {
    required Color color,
  }) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall?.copyWith(
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color: color,
    );
  }

  static TextStyle? compactBadge(
    BuildContext context, {
    required Color color,
  }) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall?.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: color,
    );
  }

  static TextStyle? menuItem(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: color ?? theme.colorScheme.onSurface,
    );
  }

  static TextStyle? overlayTitle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    );
  }

  static TextStyle? overlayBody(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
  }

  static TextStyle? heroDisplay(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.displayLarge?.copyWith(color: color);
  }

  static TextStyle? heroCode(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.displayLarge?.copyWith(
      fontSize: 40,
      fontWeight: FontWeight.bold,
      color: color ?? theme.colorScheme.primary,
    );
  }

  static TextStyle? timerDisplay(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.displayLarge?.copyWith(
      fontSize: 44,
      fontWeight: FontWeight.bold,
      color: color ?? theme.colorScheme.onSurface,
    );
  }

  static TextStyle? detailHeroTitle(BuildContext context) {
    return Theme.of(context).textTheme.displaySmall;
  }
}

class AppSizes {
  static const double avatarSm = 32.0;
  static const double avatarMd = 44.0;
  static const double avatarLg = 48.0;
  static const double avatarXl = 72.0;
  static const double avatarHero = 120.0;
  static const double quickCallButton = 44.0;
  static const double audioPlayButtonRadius = 26.0;
  static const double patientActionHeight = 52.0;
  static const double compactButtonHeight = 40.0;
  static const double buttonHeight = 56.0;
  static const double sheetMaxWidth = 520.0;
  static const double otpBoxHeight = 56.0;
  static const double progressIndicatorSm = 22.0;
  static const double progressStrokeWidth = 2.0;
  static const double iconXs = 14.0;
  static const double iconSm = 20.0;
  static const double iconMd = 24.0;
  static const double stepIndicatorHeight = 4.0;
  static const double borderWidthThin = 1.0;
  static const double borderWidthFocused = 2.0;
}

class AppDurations {
  static const Duration short = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 250);
}

class AppRadius {
  static const xs = BorderRadius.all(Radius.circular(4));
  static const sm = BorderRadius.all(Radius.circular(8));
  static const md = BorderRadius.all(Radius.circular(12));
  static const lg = BorderRadius.all(Radius.circular(16));
  static const xl = BorderRadius.all(Radius.circular(20));
  static const xxl = BorderRadius.all(Radius.circular(24));
  static const full = BorderRadius.all(Radius.circular(999));
}

class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
}
