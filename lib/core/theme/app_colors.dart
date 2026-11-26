import 'package:flutter/material.dart';

/// Curated 2%-role accent presets for NoteSync.
///
/// Legacy keys (`indigo`, `teal`, `pink`, `purple`) from earlier versions are
/// mapped transparently to the curated presets so persisted user preferences
/// never break.
enum NoteSyncAccentPreset {
  amber(
    key: 'amber',
    label: 'Warm Amber',
    lightColor: Color(0xFFD97706),
    darkColor: Color(0xFFF59E0B),
    onLight: Colors.white,
    onDark: Color(0xFF111315),
  ),
  ink(
    key: 'ink',
    label: 'Monochrome Ink',
    lightColor: Color(0xFF111827),
    darkColor: Color(0xFFF3F4F6),
    onLight: Colors.white,
    onDark: Color(0xFF111315),
  ),
  sage(
    key: 'sage',
    label: 'Calm Sage',
    lightColor: Color(0xFF0F766E),
    darkColor: Color(0xFF2DD4BF),
    onLight: Colors.white,
    onDark: Color(0xFF111315),
  ),
  slate(
    key: 'slate',
    label: 'Crisp Slate',
    lightColor: Color(0xFF334155),
    darkColor: Color(0xFF94A3B8),
    onLight: Colors.white,
    onDark: Color(0xFF111315),
  );

  final String key;
  final String label;
  final Color lightColor;
  final Color darkColor;
  final Color onLight;
  final Color onDark;

  const NoteSyncAccentPreset({
    required this.key,
    required this.label,
    required this.lightColor,
    required this.darkColor,
    required this.onLight,
    required this.onDark,
  });

  Color resolve({required bool isDark}) => isDark ? darkColor : lightColor;
  Color resolveOnAccent({required bool isDark}) => isDark ? onDark : onLight;

  static const Map<String, String> _legacyKeyMap = {
    'indigo': 'slate',
    'teal': 'sage',
    'pink': 'amber',
    'purple': 'ink',
  };

  static String normalizeKey(String? rawKey) {
    if (rawKey == null || rawKey.isEmpty) return amber.key;
    final mapped = _legacyKeyMap[rawKey] ?? rawKey;
    for (final preset in values) {
      if (preset.key == mapped) return preset.key;
    }
    return amber.key;
  }

  static NoteSyncAccentPreset fromKey(String? rawKey) {
    final normalized = normalizeKey(rawKey);
    return values.firstWhere(
      (preset) => preset.key == normalized,
      orElse: () => amber,
    );
  }
}

/// 90 / 8 / 2 surface, border, and ink palettes for Light, Dark, and OLED Black.
class NoteSyncColors {
  final Color canvas;
  final Color surface;
  final Color subtleFill;
  final Color border;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color danger;
  final Color success;
  final Color warning;

  const NoteSyncColors({
    required this.canvas,
    required this.surface,
    required this.subtleFill,
    required this.border,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.danger,
    required this.success,
    required this.warning,
  });

  static const light = NoteSyncColors(
    canvas: Color(0xFFF8F9FA),
    surface: Color(0xFFFFFFFF),
    subtleFill: Color(0xFFF2F3F5),
    border: Color(0xFFE5E7EB),
    inkPrimary: Color(0xFF111827),
    inkSecondary: Color(0xFF4B5563),
    inkMuted: Color(0xFF6B7280),
    danger: Color(0xFFDC2626),
    success: Color(0xFF16A34A),
    warning: Color(0xFFD97706),
  );

  static const dark = NoteSyncColors(
    canvas: Color(0xFF111315),
    surface: Color(0xFF181A1F),
    subtleFill: Color(0xFF1F2229),
    border: Color(0xFF262930),
    inkPrimary: Color(0xFFF3F4F6),
    inkSecondary: Color(0xFFB8BCC6),
    inkMuted: Color(0xFF8E929B),
    danger: Color(0xFFF87171),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
  );

  static const pureBlack = NoteSyncColors(
    canvas: Color(0xFF000000),
    surface: Color(0xFF121417),
    subtleFill: Color(0xFF181B20),
    border: Color(0xFF22262E),
    inkPrimary: Color(0xFFF3F4F6),
    inkSecondary: Color(0xFFB8BCC6),
    inkMuted: Color(0xFF8E929B),
    danger: Color(0xFFF87171),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
  );

  static NoteSyncColors resolve({required bool isDark, required bool isPureBlack}) {
    if (!isDark) return light;
    return isPureBlack ? pureBlack : dark;
  }
}
