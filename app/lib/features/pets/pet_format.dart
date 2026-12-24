import '../../core/date/jst.dart';
import '../../core/l10n.dart';

/// 全角の数字と小数点を半角にする。
String toHalfWidth(String value) => value
    .replaceAllMapped(
      RegExp('[０-９]'),
      (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xFEE0),
    )
    .replaceAll(RegExp('[．。]'), '.');

/// 体重の入力値。整数3桁・小数2桁まで。空や形式違いは null。
double? parseWeight(String value) {
  final text = toHalfWidth(value.trim());
  return RegExp(r'^\d{1,3}(\.\d{1,2})?$').hasMatch(text)
      ? double.parse(text)
      : null;
}

/// 体重の表示（単位なし）。小数は2桁までで、末尾の 0 は省く。
String formatWeight(double weight) {
  final text = weight.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return text == '-0' ? '0' : text;
}

/// 画面に出す体重の数字。小数は少なくとも1桁（8 → 8.0）。入力欄には使わない。
String displayWeight(double weight) {
  final text = formatWeight(weight);
  return text.contains('.') ? text : '$text.0';
}

/// 数字の後ろの単位。数字と単位の間では改行しない。
const kgUnit = '\u00A0kg';

/// 画面に出す体重（単位つき）。
String weightText(double weight) => '${displayWeight(weight)}$kgUnit';

/// 日本時間の今日時点の年齢。未来の日付は null。
String? ageLabel(AppLocalizations l10n, String birthDate, {DateTime? now}) {
  final birth = parseDate(birthDate);
  final today = todayJst(now: now);
  final months =
      (today.year - birth.year) * 12 +
      today.month -
      birth.month -
      (today.day < birth.day ? 1 : 0);
  if (months < 0) return null;
  if (months < 12) return l10n.ageMonths(months);
  final years = months ~/ 12;
  final rest = months % 12;
  return rest == 0 ? l10n.ageYears(years) : l10n.ageYearsMonths(years, rest);
}
