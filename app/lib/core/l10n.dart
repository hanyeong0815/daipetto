import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  /// 端末の言語の文言。
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// 表示の時点の言語で文言を作る。画面の状態にはこれを持ち、言語の切り替えに追従させる。
typedef LocalizedText = String Function(AppLocalizations l10n);
