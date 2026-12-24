import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../date/jst.dart';
import '../l10n.dart';

/// 予定の行の左に置く暦のタイル（曜日・日・月）。日付の全体は行の文章にあるので読み上げない。
class DateStamp extends StatelessWidget {
  const DateStamp(
    this.date, {
    super.key,
    this.overdue = false,
    this.neutral = false,
  });

  /// yyyy-MM-dd
  final String date;
  final bool overdue;

  /// 完了・中止など、これからの予定ではないもの。
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final day = parseDate(date);
    final locale = context.l10n.localeName;
    final (fill, color) = overdue
        ? (colors.errorContainer, colors.onErrorContainer)
        : neutral
        ? (colors.surfaceContainerHighest, colors.onSurfaceVariant)
        : (colors.secondaryContainer, colors.onSecondaryContainer);
    final small = theme.textTheme.labelMedium?.copyWith(
      color: color,
      height: 1.3,
    );
    return ExcludeSemantics(
      child: Ink(
        width: 60,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(14),
        ),
        // タイルの大きさは固定なので、文字の拡大はしない
        child: MediaQuery.withNoTextScaling(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(DateFormat.E(locale).format(day), style: small),
              Text(
                '${day.day}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: color,
                  height: 1.15,
                ),
              ),
              Text(DateFormat.MMM(locale).format(day), style: small),
            ],
          ),
        ),
      ),
    );
  }
}
