import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 大きな数字と小さな単位。読み上げは [semanticsLabel] があればそれを使う。
class Figure extends StatelessWidget {
  const Figure(
    this.value,
    this.unit, {
    super.key,
    this.style,
    this.semanticsLabel,
  });

  final String value;

  /// 数字の後ろに続ける文字（前の空白も含める）。
  final String unit;

  /// 数字の文字の形。null なら `headlineLarge`。
  final TextStyle? style;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        text: value,
        children: [
          TextSpan(
            text: unit,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      style: style ?? theme.textTheme.headlineLarge,
      semanticsLabel: semanticsLabel,
    );
  }
}

/// 塗りの小さなラベル。[alert] は超過などの注意、[neutral] は良し悪しのない値。
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.alert = false,
    this.neutral = false,
    this.icon,
  });

  final String text;
  final bool alert;
  final bool neutral;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (fill, color) = alert
        ? (colors.error, colors.onError)
        : neutral
        ? (colors.surfaceContainerHighest, colors.onSurfaceVariant)
        : (colors.secondaryContainer, colors.onSecondaryContainer);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.labelLarge?.copyWith(
                color: color,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 1件の面の右上に置く「⋮」。[items] は表示名・読み上げ・実行。
class RowMenu extends StatelessWidget {
  const RowMenu({
    super.key,
    required this.tooltip,
    required this.enabled,
    required this.items,
  });

  final String tooltip;
  final bool enabled;
  final List<({String label, String semantics, VoidCallback run, bool danger})>
  items;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: tooltip,
    enabled: enabled,
    onSelected: (run) => run(),
    itemBuilder: (context) => [
      for (final item in items)
        PopupMenuItem(
          value: item.run,
          child: Text(
            item.label,
            semanticsLabel: item.semantics,
            style: item.danger
                ? TextStyle(color: Theme.of(context).colorScheme.error)
                : null,
          ),
        ),
    ],
  );
}

/// 項目の種類を示すアイコンの角丸タイル。[neutral] は確認済みなど、目立たせないもの。
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.neutral = false});

  final IconData icon;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: neutral
            ? colors.surfaceContainerHighest
            : colors.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: neutral ? colors.onSurfaceVariant : colors.onSecondaryContainer,
      ),
    );
  }
}

/// 絵や日付のタイルの右に内容を置く。文字を大きくしたときは、幅が足りないので縦に積む。
class Beside extends StatelessWidget {
  const Beside({
    super.key,
    required this.leading,
    required this.child,
    this.tappable = false,
    this.top = false,
  });

  /// 上端をそろえる。
  final bool top;

  final Widget leading;
  final Widget child;

  /// 右端に「開ける」印を付ける（縦に積むときは省く）。
  final bool tappable;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading,
          const SizedBox(height: Spacing.xs),
          child,
        ],
      );
    }
    return Row(
      crossAxisAlignment: top
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        leading,
        const SizedBox(width: Spacing.md),
        Expanded(child: child),
        if (tappable) const Icon(Icons.chevron_right),
      ],
    );
  }
}
