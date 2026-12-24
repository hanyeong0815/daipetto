import 'package:flutter/material.dart';

/// 首輪の名札。中に名前の頭文字か [icon] を入れる。飾りなので読み上げない。
class PetTag extends StatelessWidget {
  const PetTag(String this.name, {super.key, this.size = 48}) : icon = null;

  const PetTag.icon(IconData this.icon, {super.key, this.size = 48})
    : name = null;

  final String? name;
  final IconData? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initial = name?.trim().characters.firstOrNull ?? '';
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size * 1.2,
        child: CustomPaint(
          painter: _TagPainter(colors.primaryContainer, colors.outline),
          child: Padding(
            padding: EdgeInsets.only(top: size * 0.4),
            child: Center(
              child: icon != null
                  ? Icon(
                      icon,
                      size: size * 0.5,
                      color: colors.onPrimaryContainer,
                    )
                  : Text(
                      initial,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: size * 0.42,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  const _TagPainter(this.fill, this.ring);

  final Color fill;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final hole = Offset(w / 2, w * 0.33);
    // 円板の上に穴を抜き、首輪につなぐ輪を通す
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromLTWH(0, w * 0.2, w, w)),
        Path()..addOval(Rect.fromCircle(center: hole, radius: w * 0.065)),
      ),
      Paint()..color = fill,
    );
    canvas.drawCircle(
      Offset(w / 2, w * 0.18),
      w * 0.14,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.05,
    );
  }

  @override
  bool shouldRepaint(_TagPainter old) => old.fill != fill || old.ring != ring;
}
