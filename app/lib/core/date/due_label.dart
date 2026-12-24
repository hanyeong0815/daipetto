import '../l10n.dart';

/// 接種日までの日数を言葉にする（負の値は超過）。
String dueLabel(AppLocalizations l10n, int days) => switch (days) {
  < 0 => l10n.daysOverdue(-days),
  0 => l10n.today,
  _ => l10n.daysLeft(days),
};
