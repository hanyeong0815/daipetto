import 'package:daipetto/core/widgets/bullet_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('箇条書きの行だけ記号を分け、折り返しを記号の後ろにそろえる', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BulletText('(1) 見出し\n・日本語の行\n\n· 한국어 줄')),
      ),
    );
    for (final text in ['(1) 見出し', '・', '日本語の行', '', '·', '한국어 줄']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(
      tester.getTopLeft(find.text('日本語の行')).dx,
      greaterThan(tester.getTopRight(find.text('・')).dx),
    );
  });
}
