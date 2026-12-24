import 'package:flutter/material.dart';

/// 予定の行の左に置く月日。日付の全体は行の文章にあるので読み上げない。
class DateStamp extends StatelessWidget {
  const DateStamp(this.date, {super.key, this.overdue = false});

  /// yyyy-MM-dd
  final String date;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final parts = date.split('-').skip(1).map(int.parse).join('/');
    return ExcludeSemantics(
      child: Container(
        width: 64,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: overdue ? colors.errorContainer : colors.secondaryContainer,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          parts,
          textScaler: TextScaler.noScaling,
          style: theme.textTheme.titleMedium?.copyWith(
            color: overdue
                ? colors.onErrorContainer
                : colors.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}
