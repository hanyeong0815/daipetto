import 'package:flutter/widgets.dart' show Locale;

import '../l10n.dart';

/// サーバーのエラーを端末の言語にする。日本語はサーバーの文言をそのまま出す。
/// サーバーに code を追加したら、ここと両方の ARB に追加する。
String serverErrorText(AppLocalizations l10n, String? code, String message) {
  if (l10n.localeName == 'ja') return message;
  return switch (code) {
    'AUTH-001' => l10n.serverAuth001,
    'AUTH-002' || 'USER-004' => l10n.serverAuth002,
    'AUTH-003' => l10n.serverAuth003,
    'AUTH-004' => l10n.serverAuth004,
    'AUTH-005' => l10n.serverAuth005,
    'AUTH-006' => l10n.serverAuth006,
    'AUTH-007' => l10n.serverAuth007,
    'AUTH-999' => l10n.serverAuth999,
    'USER-001' => l10n.serverUser001,
    'USER-002' => l10n.checkInput,
    'USER-003' => l10n.serverUser003,
    'USER-005' => l10n.serverUser005,
    'USER-006' => l10n.serverUser006,
    'USER-007' => l10n.serverUser007,
    'USER-999' => l10n.serverUser999,
    'PET-001' => l10n.serverPet001,
    'PET-002' => l10n.serverPet002,
    'PET-999' => l10n.serverPet999,
    'HEALTH-001' => l10n.serverHealth001,
    'HEALTH-002' ||
    'VACCINATION-002' ||
    'ANALYSIS-001' => l10n.serverNotOwnedPet,
    'HEALTH-999' => l10n.serverHealth999,
    'NOTIFICATION-001' => l10n.serverNotification001,
    'NOTIFICATION-002' => l10n.serverNotification002,
    'NOTIFICATION-999' => l10n.serverNotification999,
    'VACCINATION-001' => l10n.serverVaccination001,
    'VACCINATION-003' => l10n.serverVaccination003,
    'VACCINATION-999' => l10n.serverVaccination999,
    'ANALYSIS-002' => l10n.serverAnalysis002,
    'ANALYSIS-003' => l10n.serverAnalysis003,
    'ANALYSIS-999' => l10n.serverAnalysis999,
    'VALIDATION-001' => _validationText(l10n, message),
    'COMMON-001' => l10n.serverCommon001,
    'COMMON-002' => l10n.serverCommon002,
    'COMMON-003' => l10n.serverCommon003,
    'SERVER-001' => l10n.serverServer001,
    _ => l10n.errorUnknown,
  };
}

/// 入力エラーは項目ごとの文言で返る。日本語の文言が一致するものは同じ意味の訳にし、
/// それ以外（サーバーの検証ライブラリの既定文言など）は一般的な案内にする。
String _validationText(AppLocalizations l10n, String message) {
  final ja = lookupAppLocalizations(const Locale('ja'));
  for (final text in <LocalizedText>[
    (l) => l.emailRequired,
    (l) => l.emailFormat,
    (l) => l.emailTooLong,
    (l) => l.passwordRequired,
    (l) => l.passwordLength,
    (l) => l.passwordLettersDigits,
    (l) => l.passwordTooLong,
    (l) => l.nicknameRequired,
    (l) => l.nicknameTooLong,
    (l) => l.memoTooLong,
  ]) {
    if (text(ja) == message) return text(l10n);
  }
  return l10n.checkInput;
}
