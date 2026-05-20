import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color textDark;
  final Color textMedium;
  final Color textLight;
  final Color divider;
  final Color cardShadow;

  const AppColors({
    required this.background,
    required this.surface,
    required this.textDark,
    required this.textMedium,
    required this.textLight,
    required this.divider,
    required this.cardShadow,
  });

  static const light = AppColors(
    background: Color(0xFFF8F9FE),
    surface: Color(0xFFFFFFFF),
    textDark: Color(0xFF2D3436),
    textMedium: Color(0xFF636E72),
    textLight: Color(0xFFB2BEC3),
    divider: Color(0xFFF0F0F0),
    cardShadow: Color(0x1A6C5CE7),
  );

  static const dark = AppColors(
    background: Color(0xFF0D0D1A),
    surface: Color(0xFF1A1A2E),
    textDark: Color(0xFFF0F0F5),
    textMedium: Color(0xFFB2BEC3),
    textLight: Color(0xFF636E72),
    divider: Color(0xFF2D2D4A),
    cardShadow: Color(0x00000000),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? textDark,
    Color? textMedium,
    Color? textLight,
    Color? divider,
    Color? cardShadow,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      textDark: textDark ?? this.textDark,
      textMedium: textMedium ?? this.textMedium,
      textLight: textLight ?? this.textLight,
      divider: divider ?? this.divider,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      textDark: Color.lerp(textDark, other.textDark, t)!,
      textMedium: Color.lerp(textMedium, other.textMedium, t)!,
      textLight: Color.lerp(textLight, other.textLight, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => AppColors.of(this);
}
