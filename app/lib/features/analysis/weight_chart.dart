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
    String kg(double v) => weightText(v);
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
      child: _plot(context, axis, style, kg),
    );
  }

  /// 目盛りの値は線の右端に置く。文字を大きくしたら、グラフの幅が減らないように上下へ回す。
  Widget _plot(
    BuildContext context,
    ({double min, double max}) axis,
    TextStyle? style,
    String Function(double) kg,
  ) {
    const height = 160.0;
    final beside = MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    final colors = Theme.of(context).colorScheme;
    final chart = SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _WeightPainter(points, colors.primary, colors.outlineVariant),
      ),
    );
    final dates = Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: Spacing.md,
      children: [
        Text(points.first.date, style: style),
        if (points.length > 1) Text(points.last.date, style: style),
      ],
    );
    Widget right(String text) => Align(
      alignment: Alignment.centerRight,
      child: Text(text, style: style),
    );
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!beside) right(kg(axis.max)),
        chart,
        if (!beside) right(kg(axis.min)),
        dates,
      ],
    );
    if (!beside) return column;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: column),
        const SizedBox(width: Spacing.xs),
        SizedBox(
          height: height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(kg(axis.max), style: style),
              Text(kg(axis.min), style: style),
            ],
          ),
        ),
      ],
    );
  }
}

/// 目盛りのない小さな推移の線。値は隣の文章で示すので読み上げない。
class WeightSparkline extends StatelessWidget {
  const WeightSparkline({super.key, required this.points});

  final List<WeightPoint> points;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.infinite,
      painter: _WeightPainter(
        points,
        Theme.of(context).colorScheme.primary,
        null,
      ),
    ),
  );
}

class _WeightPainter extends CustomPainter {
  _WeightPainter(this.points, this.color, this.gridColor);

  static const _inset = 6.0;

  final List<WeightPoint> points;
  final Color color;

  /// null なら目盛り線を描かない。
  final Color? gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (gridColor case final color?) {
      final grid = Paint()..color = color;
      for (final y in [_inset, size.height - _inset]) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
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
