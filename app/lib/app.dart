import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class DaipettoApp extends ConsumerWidget {
  const DaipettoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Daipetto',
    theme: buildTheme(),
    darkTheme: buildTheme(Brightness.dark),
    locale: const Locale('ja'),
    supportedLocales: const [Locale('ja')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    routerConfig: ref.watch(routerProvider),
    // AppBar の無い画面でもステータスバーを背景になじませ、
    // ステータスバーとナビゲーションバーのアイコンをテーマに合わせる
    builder: (context, child) {
      final brightness = Theme.of(context).brightness;
      final icons = brightness == Brightness.light
          ? Brightness.dark
          : Brightness.light;
      return AnnotatedRegion(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: icons,
          statusBarBrightness: brightness,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarIconBrightness: icons,
        ),
        child: child!,
      );
    },
  );
}
