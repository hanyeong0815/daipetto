import 'package:flutter/material.dart';

/// 余白の定数。
abstract final class Spacing {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

const _primary = Color(0xFF006D37);

ThemeData buildTheme([Brightness brightness = Brightness.light]) {
  final colors = brightness == Brightness.light
      ? _lightColors()
      : _darkColors();
  const buttonSize = Size(48, 48);
  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: buttonSize),
    ),
    // 既定の年月の色（本文色の60%）は、明るい画面で 4.5:1 に届かない
    datePickerTheme: DatePickerThemeData(
      subHeaderForegroundColor: colors.onSurfaceVariant,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// ダークは seed の結果を使う。カード（surfaceContainerLowest）だけは
/// 背景より暗く沈むので、一段明るい色にする。
ColorScheme _darkColors() {
  final seed = ColorScheme.fromSeed(
    seedColor: _primary,
    brightness: Brightness.dark,
  );
  return seed.copyWith(surfaceContainerLowest: seed.surfaceContainer);
}

ColorScheme _lightColors() =>
    ColorScheme.fromSeed(seedColor: _primary).copyWith(
      primary: _primary,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFF27AE60),
      onPrimaryContainer: const Color(0xFF00391A),
      secondary: const Color(0xFF586062),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFDAE1E3),
      onSecondaryContainer: const Color(0xFF5D6466),
      tertiary: const Color(0xFFA7344C),
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFF26D83),
      onTertiaryContainer: const Color(0xFF670021),
      error: const Color(0xFFBA1A1A),
      onError: Colors.white,
      errorContainer: const Color(0xFFFFDAD6),
      onErrorContainer: const Color(0xFF93000A),
      surface: const Color(0xFFF4FBF1),
      onSurface: const Color(0xFF171D17),
      onSurfaceVariant: const Color(0xFF3D4A3F),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFEFF6EC),
      surfaceContainer: const Color(0xFFE9F0E6),
      surfaceContainerHigh: const Color(0xFFE3EAE0),
      surfaceContainerHighest: const Color(0xFFDDE5DB),
      outline: const Color(0xFF6D7A6E),
      outlineVariant: const Color(0xFFBCCABC),
      inverseSurface: const Color(0xFF2B322C),
      onInverseSurface: const Color(0xFFECF3E9),
      inversePrimary: const Color(0xFF61DE8A),
    );
