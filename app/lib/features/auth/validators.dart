// サーバーの入力条件に合わせる。最終判定はサーバーが行う。
import 'dart:convert';

String? validateEmail(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'メールアドレスを入力してください。';
  if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(text)) {
    return 'メールアドレス形式で入力してください。';
  }
  if (text.length > 255) return 'メールアドレスは255文字以内で入力してください。';
  return null;
}

String? validateLoginPassword(String? value) =>
    (value ?? '').trim().isEmpty ? 'パスワードを入力してください。' : null;

String? validateNewPassword(String? value) {
  final empty = validateLoginPassword(value);
  if (empty != null) return empty;
  if (value!.length < 8 || value.length > 100) {
    return 'パスワードは8文字以上100文字以内で入力してください。';
  }
  if (!value.contains(RegExp('[A-Za-z]')) || !value.contains(RegExp('[0-9]'))) {
    return 'パスワードは英字と数字の両方を含めてください。';
  }
  // サーバーのハッシュ方式（BCrypt）が扱えるのは72バイトまで
  if (utf8.encode(value).length > 72) {
    return 'パスワードは72バイト以内で入力してください。';
  }
  return null;
}

String? validateNickname(String? value) {
  if ((value ?? '').trim().isEmpty) return 'ニックネームを入力してください。';
  if (value!.length > 50) return 'ニックネームは50文字以内で入力してください。';
  return null;
}
