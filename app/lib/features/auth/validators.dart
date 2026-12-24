// サーバーの入力条件に合わせる。最終判定はサーバーが行う。
import 'dart:convert';

import '../../core/l10n.dart';

String? validateEmail(AppLocalizations l10n, String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return l10n.emailRequired;
  if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(text)) {
    return l10n.emailFormat;
  }
  if (text.length > 255) return l10n.emailTooLong;
  return null;
}

String? validateLoginPassword(AppLocalizations l10n, String? value) =>
    (value ?? '').trim().isEmpty ? l10n.passwordRequired : null;

String? validateNewPassword(AppLocalizations l10n, String? value) {
  final empty = validateLoginPassword(l10n, value);
  if (empty != null) return empty;
  if (value!.length < 8 || value.length > 100) {
    return l10n.passwordLength;
  }
  if (!value.contains(RegExp('[A-Za-z]')) || !value.contains(RegExp('[0-9]'))) {
    return l10n.passwordLettersDigits;
  }
  // サーバーのハッシュ方式（BCrypt）が扱えるのは72バイトまで
  if (utf8.encode(value).length > 72) {
    return l10n.passwordTooLong;
  }
  return null;
}

String? validateNickname(AppLocalizations l10n, String? value) {
  if ((value ?? '').trim().isEmpty) return l10n.nicknameRequired;
  if (value!.length > 50) return l10n.nicknameTooLong;
  return null;
}
