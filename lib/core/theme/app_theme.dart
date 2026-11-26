import 'package:flutter/material.dart';
import '../../presentation/providers/theme_provider.dart';
import 'app_colors.dart';
import 'app_tokens.dart';

class AppTheme {
  static ThemeData buildTheme(CustomThemeState themeState, {required bool isDark}) {
    final colors = NoteSyncColors.resolve(
      isDark: isDark,
      isPureBlack: themeState.isPureBlack,
    );
    final preset = NoteSyncAccentPreset.fromKey(themeState.primaryColorKey);
    final accent = preset.resolve(isDark: isDark);
    final onAccent = preset.resolveOnAccent(isDark: isDark);
    final fontFamily = themeState.fontFamily;
    final tokens = NoteSyncTokens.from(
      colors: colors,
      preset: preset,
      isDark: isDark,
    );

    final ColorScheme colorScheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: colors.subtleFill,
      onPrimaryContainer: colors.inkPrimary,
      secondary: accent,
      onSecondary: onAccent,
      secondaryContainer: colors.subtleFill,
      onSecondaryContainer: colors.inkPrimary,
      error: colors.danger,
      onError: Colors.white,
      surface: colors.surface,
      onSurface: colors.inkPrimary,
      onSurfaceVariant: colors.inkSecondary,
      outline: colors.border,
      outlineVariant: colors.border,
      surfaceContainerLowest: colors.canvas,
      surfaceContainerLow: colors.surface,
      surfaceContainer: colors.subtleFill,
      surfaceContainerHigh: colors.subtleFill,
      surfaceContainerHighest: colors.subtleFill,
    );

    final textTheme = NoteSyncTypography.buildTextTheme(
      colors: colors,
      fontFamily: fontFamily,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.canvas,
      canvasColor: colors.canvas,
      dividerColor: colors.border,
      fontFamily: fontFamily,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.canvas,
        foregroundColor: colors.inkPrimary,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colors.inkPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          fontFamily: fontFamily,
        ),
        iconTheme: IconThemeData(color: colors.inkPrimary),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        color: colors.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.card),
          side: BorderSide(
            color: colors.border,
            width: NoteSyncBorders.hairlineWidth,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.lg),
          side: BorderSide(
            color: colors.border,
            width: NoteSyncBorders.hairlineWidth,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(NoteSyncRadii.sheetTop),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        backgroundColor: accent,
        foregroundColor: onAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.lg),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          backgroundColor: accent,
          foregroundColor: onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NoteSyncRadii.input),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        elevation: 0,
        pressElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colors.subtleFill,
        selectedColor: colors.surface,
        side: BorderSide(
          color: colors.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.pill),
        ),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          color: colors.inkPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: NoteSyncBorders.hairlineWidth,
        space: NoteSyncBorders.hairlineWidth,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.subtleFill,
        hintStyle: TextStyle(color: colors.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.input),
          borderSide: BorderSide(
            color: colors.border,
            width: NoteSyncBorders.hairlineWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.input),
          borderSide: BorderSide(
            color: colors.border,
            width: NoteSyncBorders.hairlineWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.input),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
    );
  }
}
