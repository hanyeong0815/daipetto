import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/l10n.dart';

class DaipettoApp extends ConsumerWidget {
  const DaipettoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Daipetto',
    theme: buildTheme(),
    darkTheme: buildTheme(Brightness.dark),
    // 端末の言語に従う。韓国語以外は日本語（supportedLocales の先頭）
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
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
        // 言語はここで決まるので、韓国語の書体もここで当てる
        child: context.l10n.localeName == 'ko'
            ? Theme(data: buildTheme(brightness, true), child: child!)
            : child!,
      );
    },
  );
}
