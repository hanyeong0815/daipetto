import 'dart:async';

import 'package:daipetto/core/date/jst.dart';
import 'package:daipetto/features/analysis/analysis_api.dart';
import 'package:daipetto/features/notifications/notification_api.dart';
import 'package:daipetto/core/theme/app_theme.dart';
import 'package:daipetto/features/pets/pet_api.dart';
import 'package:daipetto/features/pets/pet_detail_screen.dart';
import 'package:daipetto/features/pets/pet_form_screen.dart';
import 'package:daipetto/features/pets/pet_format.dart';
import 'package:daipetto/features/pets/pet_list_screen.dart';
import 'package:dio/dio.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support.dart';

const _longName = 'とてもとても長い名前のペットちゃんですよろしくね';

Map<String, Object?> _detail({String name = 'ポチ'}) => {
  'id': 1,
  'name': name,
  'petType': 'DOG',
  'birthDate': '2020-01-15',
  'gender': 'MALE',
  'weight': 5.5,
  'breed': '柴犬',
  'neutered': true,
  'microchipNumber': '123456789012345',
};

/// メソッドとパスごとの応答。送られた要求は [calls] に残す。
class _Server {
  _Server([this.overrides = const {}]);

  Map<String, FakeHandler> overrides;
  final calls = <String>[];
  final bodies = <Object?>[];

  late final adapter = FakeAdapter((request) {
    final key = '${request.method} ${request.path}';
    calls.add(key);
    if (request.method != 'GET') bodies.add(request.data);
    return overrides[key]?.call(request) ?? _defaults(key);
  });

  int count(String key) => calls.where((c) => c == key).length;

  ResponseBody _defaults(String key) => switch (key) {
    'GET /api/v1/pets' => ok([
      {'id': 1, 'name': 'ポチ', 'petType': 'DOG', 'weight': 5.5, 'breed': '柴犬'},
    ]),
    'GET /api/v1/pets/1' => ok(_detail()),
    'GET /api/v1/pets/1/vaccinations' => ok([]),
    'GET /api/v1/pets/1/health-records' => ok([
      {'healthRecordId': 1, 'recordedDate': '2026-12-01', 'weight': 6},
    ]),
    'POST /api/v1/pets' => ok({'petId': 2}),
    _ => ok(),
  };
}

Future<GoRouter> _pump(
  WidgetTester tester,
  _Server server, {
  String location = '/pets',
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  int id(GoRouterState state) => int.parse(state.pathParameters['petId']!);
  final router = GoRouter(
    initialLocation: '/pets',
    routes: [
      GoRoute(path: '/pets', builder: (_, _) => const PetListScreen()),
      GoRoute(path: '/pets/new', builder: (_, _) => const PetFormScreen()),
      GoRoute(
        path: '/pets/:petId',
        builder: (_, state) => PetDetailScreen(petId: id(state)),
      ),
      GoRoute(
        path: '/pets/:petId/edit',
        builder: (_, state) => PetFormScreen(petId: id(state)),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: fakeOverrides(server.adapter, MemoryTokenStore()),
      child: MaterialApp.router(
        theme: buildTheme(),
        locale: const Locale('ja'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (location != '/pets') {
    unawaited(router.push(location));
    await tester.pumpAndSettle();
  }
  return router;
}

const _dependents = [
  'GET /api/v1/pets',
  'GET /api/v1/notifications',
  'GET /api/v1/analysis/pets/1/weight',
  'GET /api/v1/analysis/pets/1/health-score',
  'GET /api/v1/analysis/pets/1/vaccination/next',
];

/// 他の画面が表示中の状態を模して、依存するデータを購読し続ける。
void _keepAlive(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(PetDetailScreen)),
  );
  for (final subscription in [
    container.listen(petsProvider, (_, _) {}),
    container.listen(notificationsProvider, (_, _) {}),
    container.listen(weightTrendProvider(1), (_, _) {}),
    container.listen(healthScoreProvider(1), (_, _) {}),
    container.listen(nextVaccinationsProvider(1), (_, _) {}),
  ]) {
    addTearDown(subscription.close);
  }
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

String _text(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(_field(label)).controller!.text;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _submit = find.widgetWithText(FilledButton, '登録する');
final _update = find.widgetWithText(FilledButton, '保存する');

void main() {
  test('年齢は日本時間の今日で数える', () {
    // UTC では 1/14 でも日本は 1/15
    final now = DateTime.utc(2026, 1, 14, 15);
    expect(ageLabel(ja, '2020-01-15', now: now), '6歳');
    expect(ageLabel(ja, '2025-12-16', now: now), '0か月');
    expect(ageLabel(ja, '2024-10-15', now: now), '1歳3か月');
    expect(ageLabel(ja, '2027-01-01', now: now), isNull);
  });

  test('体重の表示と小数点の入力', () {
    expect(formatWeight(4), '4');
    expect(formatWeight(4.25), '4.25');
    expect(formatWeight(10), '10');
    expect(formatWeight(4.3 - 4.1), '0.2');
    expect(parseWeight('４。５'), 4.5);
    expect(parseWeight('４．５'), 4.5);
  });

  test('体重は全角も受け付け、桁数と符号を確認する', () {
    expect(parseWeight('１２．３４'), 12.34);
    expect(parseWeight('999'), 999);
    for (final bad in ['1000', '1.234', '-1', 'abc', '']) {
      expect(parseWeight(bad), isNull, reason: bad);
    }
  });

  testWidgets('一覧を表示して詳細を開ける', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    expect(find.text('犬 ・ 柴犬'), findsOneWidget);
    // 一覧に体重は出さない（登録時の値と最新の記録が食い違うため）
    expect(find.textContaining('kg'), findsNothing);
    await _tap(tester, find.text('ポチ'));
    // 詳細は最新の健康記録の体重
    expect(find.text('6.0\u00A0kg'), findsOneWidget);
    expect(find.text('2026-12-01'), findsOneWidget);
    expect(find.textContaining('5.5'), findsNothing);
    expect(find.text('123456789012345'), findsOneWidget);
    expect(find.text('予定はありません。'), findsOneWidget);
  });

  testWidgets('詳細の健康記録は失敗と空を区別し、再試行できる', (tester) async {
    const path = 'GET /api/v1/pets/1/health-records';
    final server = _Server({
      path: (_) => apiError(500, 'SERVER-001', '失敗しました。'),
    });
    await _pump(tester, server, location: '/pets/1');
    expect(find.textContaining('失敗しました。'), findsOneWidget);
    expect(find.text('健康記録はまだありません。'), findsNothing);

    server.overrides = {path: (_) => ok([])};
    await _tap(tester, find.text('再試行'));
    expect(find.textContaining('失敗しました。'), findsNothing);
    expect(find.text('健康記録はまだありません。'), findsOneWidget);
    expect(server.count(path), 2);
  });

  testWidgets('他の端末で削除されたペットを開いたら、一覧も取り直す', (tester) async {
    final server = _Server({
      'GET /api/v1/pets/1': (_) => apiError(404, 'PET-001', '見つかりません。'),
    });
    await _pump(tester, server, location: '/pets/1');
    expect(find.text('見つかりません。'), findsOneWidget);
    expect(server.count('GET /api/v1/pets'), 2);
  });

  testWidgets('一覧が空なら登録へ進める', (tester) async {
    await _pump(tester, _Server({'GET /api/v1/pets': (_) => ok([])}));

    expect(find.text('ペットが登録されていません。'), findsOneWidget);
    await _tap(tester, find.text('ペットを登録する'));
    expect(_submit, findsOneWidget);
  });

  testWidgets('一覧の取得に失敗したら再試行できる', (tester) async {
    final server = _Server({
      'GET /api/v1/pets': (_) => apiError(500, 'SERVER-001', '失敗しました。'),
    });
    await _pump(tester, server);
    expect(find.text('失敗しました。'), findsOneWidget);

    server.overrides = {};
    await _tap(tester, find.text('再試行'));
    expect(find.text('ポチ'), findsOneWidget);
  });

  testWidgets('名前と体重を検証し、直すと全項目を送る', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: '/pets/new');

    await tester.enterText(_field('登録時の体重'), '1000');
    await _tap(tester, _submit);
    expect(find.text('名前を入力してください。'), findsOneWidget);
    expect(find.textContaining('整数3桁'), findsOneWidget);
    expect(server.bodies, isEmpty);
    // 案内のスナックバーが消えるまで待つ
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.enterText(_field('名前（必須）'), ' タマ ');
    await tester.enterText(_field('登録時の体重'), '４．２');
    await _tap(tester, find.widgetWithText(ChoiceChip, '猫'));
    await _tap(tester, _submit);

    expect(server.bodies.single, {
      'name': 'タマ',
      'petType': 'CAT',
      'birthDate': null,
      'gender': null,
      'weight': 4.2,
      'breed': null,
      'neutered': false,
      'microchipNumber': null,
    });
    expect(find.widgetWithText(AppBar, 'マイペット'), findsOneWidget);
    expect(server.count('GET /api/v1/pets'), 2);
  });

  testWidgets('生年月日は今日まで選べて消せる', (tester) async {
    await _pump(tester, _Server(), location: '/pets/new');

    await _tap(tester, find.widgetWithText(InputDecorator, '生年月日'));
    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(formatDate(picker.lastDate), formatDate(todayJst()));
    await _tap(tester, find.text('OK'));
    expect(find.text(formatDate(todayJst())), findsOneWidget);
    await _tap(tester, find.byTooltip('生年月日をクリア'));
    expect(find.text(formatDate(todayJst())), findsNothing);
  });

  testWidgets('二度押しは1回だけ送り、失敗したら入力を残す', (tester) async {
    final response = Completer<ResponseBody>();
    final server = _Server({'POST /api/v1/pets': (_) => response.future});
    await _pump(tester, server, location: '/pets/new');

    await tester.enterText(_field('名前（必須）'), 'タマ');
    await tester.pumpAndSettle();
    await tester.ensureVisible(_submit);
    await tester.pumpAndSettle();
    await tester.tap(_submit);
    await tester.tap(_submit);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, '送信中…'));
    await tester.pump();

    response.complete(apiError(400, 'VALIDATION-001', '入力エラーです。'));
    await tester.pumpAndSettle();

    expect(server.count('POST /api/v1/pets'), 1);
    expect(find.text('入力エラーです。'), findsOneWidget);
    expect(_text(tester, '名前（必須）'), 'タマ');
    expect(_submit, findsOneWidget);
  });

  testWidgets('変更があるときだけ破棄を確認する', (tester) async {
    await _pump(tester, _Server(), location: '/pets/new');
    await _tap(tester, find.byType(BackButton));
    expect(find.widgetWithText(AppBar, 'マイペット'), findsOneWidget);

    await _tap(tester, find.byType(FloatingActionButton));
    await tester.enterText(_field('名前（必須）'), 'タマ');
    await tester.pump();
    await _tap(tester, find.byType(BackButton));
    expect(find.text('入力内容を破棄しますか？'), findsOneWidget);
    await _tap(tester, find.text('破棄する'));
    expect(find.widgetWithText(AppBar, 'マイペット'), findsOneWidget);
  });

  testWidgets('編集は取り直した詳細から始め、消した項目は null で送る', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: '/pets/1');
    server.overrides = {'GET /api/v1/pets/1': (_) => ok(_detail(name: 'ポチ丸'))};
    await _tap(tester, find.byTooltip('ペット情報を編集'));
    expect(_text(tester, '名前（必須）'), 'ポチ丸');

    await tester.enterText(_field('品種'), '');
    await tester.enterText(_field('登録時の体重'), '');
    await _tap(tester, find.byTooltip('生年月日をクリア'));
    await _tap(tester, find.widgetWithText(ChoiceChip, '未設定'));
    await _tap(tester, _update);

    expect(server.bodies.single, {
      'name': 'ポチ丸',
      'petType': 'DOG',
      'birthDate': null,
      'gender': null,
      'weight': null,
      'breed': null,
      'neutered': true,
      'microchipNumber': '123456789012345',
    });
    expect(find.byTooltip('ペット情報を編集'), findsOneWidget);
  });

  testWidgets('対象が無くなったら、再試行が失敗しても名前と編集ボタンを戻さない', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: '/pets/1');
    expect(find.byTooltip('ペット情報を編集'), findsOneWidget);

    server.overrides = {
      'GET /api/v1/pets/1': (_) => apiError(404, 'PET-001', '存在しないペットです。'),
    };
    ProviderScope.containerOf(tester.element(find.text('種類')))
        .invalidate(petProvider(1));
    await tester.pumpAndSettle();
    expect(find.byTooltip('ペット情報を編集'), findsNothing);

    server.overrides = {
      'GET /api/v1/pets/1': (_) => apiError(500, 'SERVER-001', '失敗しました。'),
    };
    await _tap(tester, find.widgetWithText(FilledButton, '再試行'));
    expect(find.text('失敗しました。'), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'ペット詳細'), findsOneWidget);
    expect(find.byTooltip('ペット情報を編集'), findsNothing);
  });

  testWidgets('詳細を読み込めるまで保存できず、裏の再取得は入力を上書きしない', (tester) async {
    final server = _Server({
      'GET /api/v1/pets/1': (_) => apiError(500, 'SERVER-001', '失敗しました。'),
    });
    await _pump(tester, server, location: '/pets/1/edit');
    expect(find.text('失敗しました。'), findsOneWidget);
    expect(_update, findsNothing);

    server.overrides = {};
    await _tap(tester, find.text('再試行'));
    await tester.enterText(_field('名前（必須）'), '入力中');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PetFormScreen)),
    );
    final gets = server.count('GET /api/v1/pets/1');
    container.invalidate(petProvider(1));
    await tester.pumpAndSettle();
    expect(server.count('GET /api/v1/pets/1'), gets + 1);
    expect(_text(tester, '名前（必須）'), '入力中');
  });

  testWidgets('削除は確認してから行い、削除したペットを取り直さない', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: '/pets/1');

    await _tap(tester, find.text('このペットを削除'));
    await _tap(tester, find.text('キャンセル'));
    expect(server.count('DELETE /api/v1/pets/1'), 0);

    await _tap(tester, find.text('このペットを削除'));
    await _tap(tester, find.text('削除する'));
    expect(server.count('DELETE /api/v1/pets/1'), 1);
    expect(server.count('GET /api/v1/pets/1'), 1);
    expect(server.count('GET /api/v1/pets'), 2);
    expect(find.widgetWithText(AppBar, 'マイペット'), findsOneWidget);
  });

  for (final (status, leaves) in [(500, false), (404, true)]) {
    testWidgets('削除に失敗($status)したらメッセージを出す', (tester) async {
      final server = _Server({
        'DELETE /api/v1/pets/1': (_) => apiError(status, 'X', '削除できません。'),
      });
      await _pump(tester, server, location: '/pets/1');
      await _tap(tester, find.text('このペットを削除'));
      await _tap(tester, find.text('削除する'));

      expect(find.text('削除できません。'), findsOneWidget);
      expect(
        find.byTooltip('ペット情報を編集'),
        leaves ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets('未対応の種類と性別は、選び直すまでそのまま送る', (tester) async {
    final server = _Server({
      'GET /api/v1/pets/1': (_) =>
          ok({..._detail(), 'petType': 'TURTLE', 'gender': 'UNKNOWN'}),
    });
    await _pump(tester, server, location: '/pets/1');
    expect(find.text('その他'), findsOneWidget);
    expect(find.textContaining('未設定'), findsOneWidget);

    await _tap(tester, find.byTooltip('ペット情報を編集'));
    expect(find.textContaining('未対応'), findsNWidgets(2));
    await _tap(tester, _update);
    expect((server.bodies.last as Map)['petType'], 'TURTLE');
    expect((server.bodies.last as Map)['gender'], 'UNKNOWN');
    // 「保存しました。」が消えるまで待つ
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await _tap(tester, find.byTooltip('ペット情報を編集'));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'その他'));
    await _tap(tester, find.widgetWithText(ChoiceChip, '未設定'));
    expect(find.textContaining('未対応'), findsNothing);
    await _tap(tester, _update);
    expect((server.bodies.last as Map)['petType'], 'OTHER');
    expect((server.bodies.last as Map)['gender'], isNull);
  });

  testWidgets('接種予定は残り日数を表示し、カードから開ける', (tester) async {
    final date = formatDate(todayJst().subtract(const Duration(days: 3)));
    final server = _Server({
      'GET /api/v1/pets/1/vaccinations': (_) => ok([
        {
          'vaccinationId': 1,
          'vaccineName': '狂犬病',
          'scheduledDate': date,
          'status': 'SCHEDULED',
        },
      ]),
    });
    await _pump(tester, server, location: '/pets/1');

    expect(find.text('狂犬病'), findsOneWidget);
    expect(find.text('予定日 $date'), findsOneWidget);
    expect(find.text('3日超過'), findsOneWidget);
    expect(find.text('ワクチン接種予定'), findsOneWidget);
  });

  testWidgets('更新したら関係するデータを取り直す', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: '/pets/1');
    _keepAlive(tester);
    await tester.pumpAndSettle();
    final before = {for (final key in _dependents) key: server.count(key)};

    await _tap(tester, find.byTooltip('ペット情報を編集'));
    final detailGets = server.count('GET /api/v1/pets/1');
    await _tap(tester, _update);

    for (final key in _dependents) {
      expect(server.count(key), before[key]! + 1, reason: key);
    }
    expect(server.count('GET /api/v1/pets/1'), detailGets + 1);
  });

  testWidgets('削除したら一覧と通知だけを取り直す', (tester) async {
    final server = _Server();
    await _pump(tester, server, location: '/pets/1');
    _keepAlive(tester);
    await tester.pumpAndSettle();
    final before = {for (final key in _dependents) key: server.count(key)};

    await _tap(tester, find.text('このペットを削除'));
    await _tap(tester, find.text('削除する'));

    for (final key in _dependents) {
      final refetched = !key.contains('/analysis/');
      expect(
        server.count(key),
        before[key]! + (refetched ? 1 : 0),
        reason: key,
      );
    }
  });

  testWidgets('文字を2倍にしてもあふれない', (tester) async {
    final server = _Server({
      'GET /api/v1/pets': (_) => ok([
        {'id': 1, 'name': _longName, 'petType': 'HAMSTER', 'breed': _longName},
      ]),
      'GET /api/v1/pets/1': (_) => ok(_detail(name: _longName)),
      'GET /api/v1/pets/1/vaccinations': (_) => ok([
        {
          'vaccinationId': 1,
          'vaccineName': _longName,
          'scheduledDate': '2030-01-01',
          'status': 'SCHEDULED',
        },
      ]),
    });
    final router = await _pump(tester, server, textScale: 2);
    for (final path in ['/pets/1', '/pets/1/edit', '/pets/new']) {
      unawaited(router.push(path));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: path);
    }
  });
}
