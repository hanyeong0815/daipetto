import 'package:flutter/material.dart';

/// 余白の定数。
abstract final class Spacing {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

/// 首輪の緑。操作（ボタン・追加・選択中）はこの1色にそろえる。
const _primary = Color(0xFF00593B);

/// 面の中の文章に続けて置く文字ボタン。左端を文章にそろえる。
final inlineButtonStyle = TextButton.styleFrom(
  padding: EdgeInsets.zero,
  alignment: AlignmentDirectional.centerStart,
);

/// [korean] では韓国語の書体を先に使う。補助の書体だけで描くと、行の高さがずれる。
ThemeData buildTheme([
  Brightness brightness = Brightness.light,
  bool korean = false,
]) {
  final family = korean ? _korean : _japanese;
  final fallback = [korean ? _japanese : _korean];
  final colors = brightness == Brightness.light
      ? _lightColors()
      : _darkColors();
  const buttonSize = Size(48, 52);
  final buttonText = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );
  final fieldShape = BorderRadius.circular(12);
  final buttonShape = BorderRadius.circular(14);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: fieldShape,
        borderSide: BorderSide(color: color, width: width),
      );
  return ThemeData(
    colorScheme: colors,
    fontFamily: family,
    fontFamilyFallback: fallback,
    textTheme: _textTheme,
    scaffoldBackgroundColor: colors.surface,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      scrolledUnderElevation: 0,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      extendedTextStyle: buttonText,
    ),
    listTileTheme: ListTileThemeData(iconColor: colors.onSurfaceVariant),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      border: border(colors.outline),
      enabledBorder: border(colors.outline),
      focusedBorder: border(colors.primary, 2),
      errorMaxLines: 3,
      helperMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
        shape: RoundedRectangleBorder(borderRadius: buttonShape),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: buttonText.copyWith(fontSize: 15),
        side: BorderSide(color: colors.outline),
        shape: RoundedRectangleBorder(borderRadius: buttonShape),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: buttonText.copyWith(fontSize: 15),
      ),
    ),
    // 選択中は塗りの強調色。灰色だと無効に見える
    chipTheme: ChipThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      selectedColor: colors.primary,
      checkmarkColor: colors.onPrimary,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.outline,
        ),
      ),
      labelStyle: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.onPrimary
              : colors.onSurface,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: const StadiumBorder(),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      indicatorColor: colors.primary,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.onPrimary
              : colors.onSurfaceVariant,
        ),
      ),
    ),
    // 既定の年月の色（本文色の60%）は、明るい画面で 4.5:1 に届かない
    datePickerTheme: DatePickerThemeData(
      subHeaderForegroundColor: colors.onSurfaceVariant,
      // 今日のマスは枠の分だけ狭い。既定の大きさでは、拡大すると幅の広い日（25など）が欠ける
      dayStyle: _textTheme.bodyMedium?.copyWith(
        fontFamily: family,
        fontFamilyFallback: fallback,
      ),
      // 見出しの欄は高さが固定で、headlineLarge のままだと文字の拡大ではみ出す
      headerHeadlineStyle: _textTheme.titleLarge?.copyWith(
        fontFamily: family,
        fontFamilyFallback: fallback,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// 日付選択の `builder`。日のマスは幅が固定で、文字を大きくしすぎると2桁の日付が欠ける。
Widget datePickerBuilder(BuildContext context, Widget? child) =>
    MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child!);

const _japanese = 'LINESeedJP';
const _korean = 'LINESeedKR';

/// 見出しは太く大きく、補足は小さく。太さは同梱した2種類（400・700）だけを使う。
const _textTheme = TextTheme(
  // 体重・点数などの大きな数字
  displaySmall: TextStyle(fontSize: 44, height: 1.15, fontWeight: _bold),
  headlineLarge: TextStyle(fontSize: 36, height: 1.2, fontWeight: _bold),
  headlineSmall: TextStyle(fontSize: 26, height: 1.35, fontWeight: _bold),
  titleLarge: TextStyle(fontSize: 21, height: 1.4, fontWeight: _bold),
  titleMedium: TextStyle(fontSize: 17, height: 1.45, fontWeight: _bold),
  titleSmall: TextStyle(fontSize: 15, height: 1.45, fontWeight: _bold),
  bodyLarge: TextStyle(fontSize: 16, height: 1.55, letterSpacing: 0),
  bodyMedium: TextStyle(fontSize: 15, height: 1.55, letterSpacing: 0),
  bodySmall: TextStyle(fontSize: 13, height: 1.5, letterSpacing: 0),
  labelLarge: TextStyle(fontSize: 15, fontWeight: _bold, letterSpacing: 0),
  labelMedium: TextStyle(fontSize: 13, fontWeight: _bold, letterSpacing: 0),
);
const _bold = FontWeight.w700;

/// ダークは seed の結果を使い、面は背景より一段明るくする。
ColorScheme _darkColors() {
  final seed = ColorScheme.fromSeed(
    seedColor: const Color(0xFF006D37),
    brightness: Brightness.dark,
  );
  return seed.copyWith(surfaceContainerLowest: seed.surfaceContainer);
}

ColorScheme _lightColors() =>
    ColorScheme.fromSeed(seedColor: _primary).copyWith(
      primary: _primary,
      onPrimary: Colors.white,
      secondaryContainer: const Color(0xFFDCEFE4),
      onSecondaryContainer: const Color(0xFF003822),
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      errorContainer: const Color(0xFFFFE1DD),
      onErrorContainer: const Color(0xFF7A120C),
      // 淡い緑の背景に、白い面を浮かべる
      surface: const Color(0xFFF1F4F0),
      onSurface: const Color(0xFF14211B),
      onSurfaceVariant: const Color(0xFF4A5A52),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF5F8F6),
      surfaceContainer: const Color(0xFFEFF4F1),
      surfaceContainerHigh: const Color(0xFFE8EFEB),
      surfaceContainerHighest: const Color(0xFFDFE8E3),
      outline: const Color(0xFF6F7F77),
      outlineVariant: const Color(0xFFD3DDD7),
      inverseSurface: const Color(0xFF14211B),
      onInverseSurface: const Color(0xFFEFF4F1),
      inversePrimary: const Color(0xFF7FD9AE),
    );
