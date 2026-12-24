import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/date/jst.dart';
import '../../core/theme/app_theme.dart';
import '../pets/pet_format.dart';
import 'analysis_api.dart';
import '../../core/l10n.dart';

/// 縦軸の範囲。全部同じ値なら上下に 0.5 kg の幅を持たせる（0 より下にはしない）。
({double min, double max}) weightAxis(List<WeightPoint> points) {
  final weights = points.map((p) => p.weight);
  final low = weights.reduce(min);
  final high = weights.reduce(max);
  // 目盛りに 3.5999999999999996 のような値を出さない
  double round(double v) => double.parse(v.toStringAsFixed(2));
  return low == high
      ? (min: max(0, round(low - 0.5)), max: round(high + 0.5))
      : (min: low, max: high);
}

/// 各点の描画位置。横は実際の日付の間隔に比例する（点は日付順、1点なら中央）。
List<Offset> chartOffsets(List<WeightPoint> points, Size size) {
  if (points.isEmpty) return const [];
  final axis = weightAxis(points);
  final first = parseDate(points.first.date);
  final span = parseDate(points.last.date).difference(first).inDays;
  return [
    for (final p in points)
      Offset(
        span == 0
            ? size.width / 2
            : size.width * parseDate(p.date).difference(first).inDays / span,
        size.height * (axis.max - p.weight) / (axis.max - axis.min),
      ),
  ];
}

/// 体重の折れ線グラフ。[points] は1件以上。
class WeightChart extends StatelessWidget {
  const WeightChart({super.key, required this.points});

  final List<WeightPoint> points;

  @override
  Widget build(BuildContext context) {
    final axis = weightAxis(points);
    final weights = points.map((p) => p.weight);
    final style = Theme.of(context).textTheme.bodySmall;
    String kg(double v) => '${formatWeight(v)} kg';
    return Semantics(
      image: true,
      excludeSemantics: true,
      label: context.l10n.chartLabel(
        points.length,
        points.first.date,
        points.last.date,
        kg(points.first.weight),
        kg(points.last.weight),
        kg(weights.reduce(min)),
        kg(weights.reduce(max)),
      ),
      // 目盛りは上下に置き、文字を大きくしてもグラフの幅が減らないようにする
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(kg(axis.max), style: style),
          SizedBox(
            height: 160,
            child: CustomPaint(
              painter: _WeightPainter(
                points,
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          Text(kg(axis.min), style: style),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Spacing.md,
            children: [
              Text(points.first.date, style: style),
              if (points.length > 1) Text(points.last.date, style: style),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter(this.points, this.color, this.gridColor);

  static const _inset = 6.0;

  final List<WeightPoint> points;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = gridColor;
    for (final y in [_inset, size.height - _inset]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final offsets = [
      for (final o in chartOffsets(
        points,
        Size(size.width - _inset * 2, size.height - _inset * 2),
      ))
        o.translate(_inset, _inset),
    ];
    final line = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < offsets.length; i++) {
      canvas.drawLine(offsets[i - 1], offsets[i], line);
    }
    for (final o in offsets) {
      canvas.drawCircle(o, 5, line);
    }
  }

  @override
  bool shouldRepaint(_WeightPainter old) =>
      old.points != points || old.color != color || old.gridColor != gridColor;
}
