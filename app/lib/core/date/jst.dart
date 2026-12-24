// サーバーと同じ基準（日本時間）の日付処理。端末のタイムゾーンには依存しない。
// 日付のみの値は「UTC の 0 時」の DateTime として扱う。

const _jstOffset = Duration(hours: 9);

/// 現在（または [instant]）の日本時間。year/hour などの各フィールドが JST の値になる。
DateTime toJst([DateTime? instant]) =>
    (instant ?? DateTime.now()).toUtc().add(_jstOffset);

/// 日本時間の今日。
DateTime todayJst({DateTime? now}) {
  final jst = toJst(now);
  return DateTime.utc(jst.year, jst.month, jst.day);
}

/// `yyyy-MM-dd` を読み取る。形式が違う、または存在しない日付は [FormatException]。
DateTime parseDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match != null) {
    final date = DateTime.utc(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    if (formatDate(date) == value) return date;
  }
  throw FormatException('日付の形式が正しくありません', value);
}

/// `yyyy-MM-dd` にする。年月日のフィールドをそのまま使うので、日付選択の戻り値にも使える。
String formatDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}';

/// 日本時間の今日からの日数（今日は 0、過去は負）。
int daysUntil(String date, {DateTime? now}) =>
    parseDate(date).difference(todayJst(now: now)).inDays;

/// サーバーの日時文字列を日本時間の `yyyy-MM-dd HH:mm` にする。オフセットが無ければ JST とみなす。
String formatDateTimeJst(String value) {
  final hasOffset = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(value);
  final jst = toJst(DateTime.parse(hasOffset ? value : '$value+09:00'));
  return '${formatDate(jst)} ${_two(jst.hour)}:${_two(jst.minute)}';
}

String _two(int n) => n.toString().padLeft(2, '0');
