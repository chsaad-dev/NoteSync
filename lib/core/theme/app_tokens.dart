import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract final class NoteSyncSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pageHorizontal = 16.0;
}

abstract final class NoteSyncRadii {
  static const double sm = 8.0;
  static const double input = 12.0;
  static const double card = 14.0;
  static const double lg = 16.0;
  static const double sheetTop = 20.0;
  static const double pill = 999.0;
}

abstract final class NoteSyncBorders {
  static const double hairlineWidth = 1.0;
}

abstract final class NoteSyncTypography {
  static const double editorBodyLineHeight = 1.55;
  static const double editorBodySize = 16.0;
  static const double noteTitleSize = 24.0;
  static const double cardTitleSize = 15.0;
  static const double sectionLabelSize = 11.0;

  static TextTheme buildTextTheme({
    required NoteSyncColors colors,
    required String? fontFamily,
  }) {
    return TextTheme(
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: noteTitleSize,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: colors.inkPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: cardTitleSize,
        fontWeight: FontWeight.w600,
        color: colors.inkPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: editorBodySize,
        height: editorBodyLineHeight,
        color: colors.inkPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14.0,
        height: 1.45,
        color: colors.inkSecondary,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12.0,
        height: 1.4,
        color: colors.inkMuted,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: sectionLabelSize,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: colors.inkMuted,
      ),
    );
  }
}

class NoteSyncTokens extends ThemeExtension<NoteSyncTokens> {
  final Color canvas;
  final Color surface;
  final Color subtleFill;
  final Color border;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color accent;
  final Color onAccent;
  final Color danger;
  final Color success;
  final Color warning;
  final double cardRadius;
  final double inputRadius;
  final double sheetTopRadius;
  final double hairlineWidth;
  final double editorBodyLineHeight;

  const NoteSyncTokens({
    required this.canvas,
    required this.surface,
    required this.subtleFill,
    required this.border,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.success,
    required this.warning,
    this.cardRadius = NoteSyncRadii.card,
    this.inputRadius = NoteSyncRadii.input,
    this.sheetTopRadius = NoteSyncRadii.sheetTop,
    this.hairlineWidth = NoteSyncBorders.hairlineWidth,
    this.editorBodyLineHeight = NoteSyncTypography.editorBodyLineHeight,
  });

  factory NoteSyncTokens.from({
    required NoteSyncColors colors,
    required NoteSyncAccentPreset preset,
    required bool isDark,
  }) {
    return NoteSyncTokens(
      canvas: colors.canvas,
      surface: colors.surface,
      subtleFill: colors.subtleFill,
      border: colors.border,
      inkPrimary: colors.inkPrimary,
      inkSecondary: colors.inkSecondary,
      inkMuted: colors.inkMuted,
      accent: preset.resolve(isDark: isDark),
      onAccent: preset.resolveOnAccent(isDark: isDark),
      danger: colors.danger,
      success: colors.success,
      warning: colors.warning,
    );
  }

  static NoteSyncTokens of(BuildContext context) {
    final ext = Theme.of(context).extension<NoteSyncTokens>();
    if (ext != null) return ext;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return NoteSyncTokens.from(
      colors: isDark ? NoteSyncColors.dark : NoteSyncColors.light,
      preset: NoteSyncAccentPreset.amber,
      isDark: isDark,
    );
  }

  @override
  NoteSyncTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? subtleFill,
    Color? border,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? accent,
    Color? onAccent,
    Color? danger,
    Color? success,
    Color? warning,
    double? cardRadius,
    double? inputRadius,
    double? sheetTopRadius,
    double? hairlineWidth,
    double? editorBodyLineHeight,
  }) {
    return NoteSyncTokens(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      subtleFill: subtleFill ?? this.subtleFill,
      border: border ?? this.border,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      cardRadius: cardRadius ?? this.cardRadius,
      inputRadius: inputRadius ?? this.inputRadius,
      sheetTopRadius: sheetTopRadius ?? this.sheetTopRadius,
      hairlineWidth: hairlineWidth ?? this.hairlineWidth,
      editorBodyLineHeight: editorBodyLineHeight ?? this.editorBodyLineHeight,
    );
  }

  @override
  NoteSyncTokens lerp(covariant ThemeExtension<NoteSyncTokens>? other, double t) {
    if (other is! NoteSyncTokens) return this;
    return NoteSyncTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      subtleFill: Color.lerp(subtleFill, other.subtleFill, t)!,
      border: Color.lerp(border, other.border, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t)!,
      inputRadius: lerpDouble(inputRadius, other.inputRadius, t)!,
      sheetTopRadius: lerpDouble(sheetTopRadius, other.sheetTopRadius, t)!,
      hairlineWidth: lerpDouble(hairlineWidth, other.hairlineWidth, t)!,
      editorBodyLineHeight: lerpDouble(editorBodyLineHeight, other.editorBodyLineHeight, t)!,
    );
  }
}
