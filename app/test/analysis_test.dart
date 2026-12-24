import 'package:daipetto/core/widgets/figure.dart';
import 'package:daipetto/features/analysis/analysis_api.dart';
import 'package:daipetto/features/analysis/analysis_screen.dart';
import 'package:daipetto/features/analysis/weight_chart.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const base = '/api/v1/analysis/pets/1';

FakeHandler server({
  List<Object?>? points,
  bool Function()? scoreFails,
  bool empty = false,
}) =>
    (r) => switch (r.path) {
      '$base/weight' => ok({
        'points': empty
            ? []
            : points ??
                  [
                    {'date': '2026-05-01', 'weight': 4.3},
                    {'date': '2026-05-10', 'weight': 4.5},
                  ],
        'summary': empty
            ? null
            : {'latest': 4.5, 'change': 0.2, 'changeRate': 4.7},
      }),
      '$base/health-score' =>
        (scoreFails?.call() ?? false)
            ? apiError(503, 'ANALYSIS-003', '分析サービスに接続できません。')
            : ok({
                'score': empty ? null : 70,
                'grade': empty ? 'NO_DATA' : 'CAUTION',
                'period': {'from': '2026-11-24', 'to': '2026-12-23'},
                'factors': [
                  {
                    'type': 'WEIGHT_CHANGE',
                    'evaluated': false,
                    'penalty': 0,
                    'value': null,
                  },
                  {
                    'type': 'SYMPTOM_FREQUENCY',
                    'evaluated': !empty,
                    'penalty': empty ? 0 : 30,
                    'value': empty ? null : 3,
                  },
                ],
              }),
      _ => ok({
        'items': empty
            ? []
            : [
                {
                  'vaccineName': '狂犬病',
                  'nextDate': '2026-12-20',
                  'lastCompletedDate': '2025-12-20',
                  'source': 'RECOMMENDED',
                  'overdue': true,
                  'daysUntil': -3,
                },
                {
                  'vaccineName': '混合',
                  'nextDate': '2026-12-30',
                  'lastCompletedDate': null,
                  'source': 'SCHEDULED',
                  'overdue': false,
                  'daysUntil': 7,
                },
              ],
      }),
    };

Future<void> pump(
  WidgetTester tester,
  FakeHandler handler, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: fakeOverrides(FakeAdapter(handler), MemoryTokenStore()),
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AnalysisScreen(petId: 1),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('横軸は日付の間隔に比例し、1点や同じ値でも描ける', () {
    const size = Size(100, 100);
    final offsets = chartOffsets(const [
      WeightPoint('2025-01-01', 4),
      WeightPoint('2025-01-02', 5),
      WeightPoint('2025-01-11', 4),
    ], size);
    expect(offsets, const [Offset(0, 100), Offset(10, 0), Offset(100, 100)]);

    expect(chartOffsets(const [WeightPoint('2025-01-01', 4)], size), const [
      Offset(50, 50),
    ]);
    expect(
      chartOffsets(const [
        WeightPoint('2020-01-01', 4),
        WeightPoint('2026-01-01', 4),
      ], size),
      const [Offset(0, 50), Offset(100, 50)],
    );
    expect(weightAxis(const [WeightPoint('2025-01-01', 4.1)]), (
      min: 3.6,
      max: 4.6,
    ));
    // F-10: 縦軸は 0 より下にしない
    expect(weightAxis(const [WeightPoint('2025-01-01', 0.2)]).min, 0);
  });

  testWidgets('要約・グラフの説明・一覧・スコアの要素・接種予定を表示する', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, server());

    expect(find.textContaining('医学的な診断ではありません'), findsOneWidget);
    expect(find.text('最新'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Figure),
        matching: find.text('4.5\u00A0kg'),
      ),
      findsOneWidget,
    );
    expect(find.text('最初の記録からの変化 +0.2\u00A0kg'), findsOneWidget);
    expect(find.text('変化率 +4.7%'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('体重の推移グラフ。2件.*最新は4.5\u00A0kg')),
      findsOneWidget,
    );
    expect(find.text('評価：注意'), findsOneWidget);
    expect(find.textContaining('評価していません'), findsOneWidget);
    expect(find.text('−30点'), findsOneWidget);
    expect(find.text('推奨（前回の接種の1年後） 2026-12-20'), findsOneWidget);
    expect(find.text('予定（登録済み） 2026-12-30'), findsOneWidget);
    expect(find.text('期限超過：3日超過'), findsOneWidget);

    await tester.ensureVisible(find.text('記録の一覧（2件）'));
    await tester.tap(find.text('記録の一覧（2件）'));
    await tester.pumpAndSettle();
    expect(find.text('2026-05-01　4.3\u00A0kg'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('失敗したセクションだけエラーになり、再試行で表示する', (tester) async {
    var failing = true;
    await pump(tester, server(scoreFails: () => failing));

    expect(find.text('分析サービスに接続できません。'), findsOneWidget);
    expect(find.text('最新'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Figure),
        matching: find.text('4.5\u00A0kg'),
      ),
      findsOneWidget,
    );
    expect(find.text('狂犬病'), findsOneWidget);

    failing = false;
    await tester.ensureVisible(find.text('再試行'));
    await tester.tap(find.text('再試行'));
    await tester.pumpAndSettle();
    expect(find.text('評価：注意'), findsOneWidget);
  });

  testWidgets('データが無ければ空の状態を出す', (tester) async {
    await pump(tester, server(empty: true));

    expect(find.text('体重の記録がまだありません。'), findsOneWidget);
    expect(find.text('評価：データ不足'), findsOneWidget);
    expect(find.text('ワクチン接種予定や接種の履歴がまだありません。'), findsOneWidget);
  });

  testWidgets('幅320・文字サイズ3倍でも目盛りがグラフを潰さない', (tester) async {
    await pump(
      tester,
      server(
        points: [
          {'date': '2026-05-01', 'weight': 123.45},
          {'date': '2026-12-01', 'weight': 125.25},
        ],
      ),
      textScale: 3,
    );
    tester.view.physicalSize = const Size(320, 640);
    await tester.pumpAndSettle();

    final plot = find.descendant(
      of: find.byType(WeightChart),
      matching: find.byType(CustomPaint),
    );
    expect(tester.getSize(plot).width, greaterThan(200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('1点・文字サイズ2倍でもはみ出さない', (tester) async {
    await pump(
      tester,
      server(
        points: [
          {'date': '2026-05-01', 'weight': 12.34},
        ],
      ),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
