import 'package:flutter/material.dart';

/// 「・」で始まる行を箇条書きにし、折り返した行を記号の後ろにそろえる。他の行はそのまま出す。
class BulletText extends StatelessWidget {
  const BulletText(this.body, {super.key, this.style});

  final String body;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final line in body.split('\n'))
        if (line.startsWith(RegExp('[\u30FB\u00B7]')))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(line.substring(0, 1), style: style),
              const SizedBox(width: 4),
              Expanded(child: Text(line.substring(1).trim(), style: style)),
            ],
          )
        else
          Text(line, style: style),
    ],
  );
}
