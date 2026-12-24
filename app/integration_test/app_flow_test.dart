// 実 API に対するアプリの通しテスト（項目 ID は TEST-ITEMS-APP.md の E 群）。
//
// flutter test integration_test/app_flow_test.dart -d <device> \
//   --dart-define=API_BASE_URL=http://10.0.2.2:18081 \
//   --dart-define=ANALYSIS_DOWN_URL=http://10.0.2.2:18084 \
//   --dart-define=E2E_SUFFIX=<ts> --dart-define=E2E_PASSWORD=<fixture> \
//   --dart-define=E2E_OTHER_PET_ID=<uB のペット ID>
//
// 前提: 使い捨て DB に app-<name>-<ts>@example.com の利用者と
// データを投入済み（毎回新しい <ts>）。
// ANALYSIS_DOWN_URL は分析サービスに接続できない同じ API。
// 端末の日付は日本時間の前日（タイムゾーン Etc/GMT+12、日本時間 21 時まで）。
import 'package:daipetto/core/date/due_label.dart';
import 'package:daipetto/core/widgets/app_card.dart';
import 'package:daipetto/core/widgets/figure.dart';
import 'package:daipetto/features/analysis/weight_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support.dart';

// アプリの jst.dart を使わずに日本時間の今日を求める
final _now = DateTime.now().toUtc().add(const Duration(hours: 9));
final today = DateTime.utc(_now.year, _now.month, _now.day);
DateTime day(int offset) => today.add(Duration(days: offset));
String ymd(DateTime d) => d.toIso8601String().substring(0, 10);
String d(int offset) => ymd(day(offset));

void passed(String id) => debugPrint('E2E PASS $id');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    for (final (name, value) in [
      ('API_BASE_URL', apiUrl),
      ('ANALYSIS_DOWN_URL', analysisDownUrl),
      ('E2E_SUFFIX', suffix),
      ('E2E_PASSWORD', password),
      ('E2E_OTHER_PET_ID', otherPetId == 0 ? '' : '$otherPetId'),
    ]) {
      if (value.isEmpty) fail('--dart-define=$name を指定してください。');
    }
  });

  void flow(String name, Future<void> Function(App app) body) =>
      testWidgets(name, (tester) async {
        final app = App(tester);
        try {
          final device = DateTime.now();
          expect(
            DateTime.utc(device.year, device.month, device.day),
            day(-1),
            reason: 'device date must be D-1',
          );
          await body(app);
        } catch (_) {
          for (final call in app.net.calls.reversed.take(25)) {
            debugPrint('E2E CALL $call');
          }
          final texts = find.byType(Text).evaluate().take(60);
          debugPrint(
            'E2E SCREEN ${[for (final e in texts) (e.widget as Text).data]}',
          );
          rethrow;
        }
      });

  flow('E-01 E-02 register and login', (app) async {
    final t = app.tester;
    await app.start();
    final nickname = 'new-$suffix';

    Future<void> register() async {
      await app.text('アカウントをお持ちでない方は会員登録');
      await app.enter('メールアドレス', email('new'));
      await app.enter('パスワード', password);
      await app.enter('パスワード確認', password);
      await app.enter('ニックネーム', nickname);
      await app.text('16歳以上です（必須）');
      await app.text('利用規約への同意（必須）');
      await app.text('プライバシーポリシーを確認しました（\u2060必\u2060須\u2060）');
      await app.text('会員登録を完了する');
    }

    await register();
    final users = app.since(0, 'POST', '/api/v1/users');
    expect(users.single.status, 201, reason: 'E-01');
    expect(
      find.text('会員登録が完了しました。ログインしてください。'),
      findsOneWidget,
      reason: 'E-01',
    );
    expect(app.location, '/login', reason: 'E-01');

    await register();
    expect(users.last.status, 409, reason: 'E-01');
    expect(find.text('既に登録済みのメールアドレスです。'), findsOneWidget, reason: 'E-01');
    expect(app.location, '/register', reason: 'E-01');
    for (final kept in [email('new'), nickname]) {
      expect(find.text(kept), findsOneWidget, reason: 'E-01 input kept');
    }
    passed('E-01');

    await app.text('ログインに戻る');
    var mark = app.net.calls.length;
    await app.login('new', secret: '${password}x');
    expect(app.since(mark).single.status, 401, reason: 'E-02');
    expect(find.text('メールアドレスまたはパスワードが正しくありません。'), findsOneWidget);
    expect(app.since(0, 'POST', '/api/v1/auth/refresh'), isEmpty);
    expect(app.location, '/login', reason: 'E-02');
    mark = app.net.calls.length;
    await app.login('new');
    await app.see(find.text('こんにちは、$nicknameさん！'));
    expect(
      app.since(mark, 'POST', '/api/v1/auth/login').single.status,
      200,
      reason: 'E-02',
    );
    expect(app.since(0, 'POST', '/api/v1/auth/refresh'), isEmpty);
    expect(t.takeException(), isNull);
    passed('E-02');
  });

  flow('E-03 empty states', (app) async {
    await app.signIn('uE');
    for (final s in [
      'Daipettoは、ペットの健康記録とワクチン接種の予定をまとめて管理するアプリです。',
      'ペットを登録する',
      '未読の通知 0件',
    ]) {
      expect(find.text(s), findsOneWidget, reason: 'E-03 home');
    }
    void noSpinner() {
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('再試行'), findsNothing, reason: 'E-03 no error');
    }

    noSpinner();
    await app.tab('ペット');
    expect(find.text('ペットが登録されていません。'), findsOneWidget, reason: 'E-03');
    noSpinner();
    await app.tab('通知');
    expect(find.text('通知はありません。ワクチン接種の予定日が近づくと、ここに届きます。'), findsOneWidget);
    noSpinner();

    await app.tab('ペット');
    await app.text('ペットを登録する');
    await app.enter('名前（必須）', 'E-empty');
    await app.text('登録する');
    await app.text('E-empty');
    final id = app.location.split('/').last;
    await app.push('/pets/$id/health');
    expect(
      find.textContaining('健康記録はまだありません。'),
      findsOneWidget,
      reason: 'E-03',
    );
    noSpinner();
    await app.back();
    await app.push('/pets/$id/vaccinations');
    expect(find.textContaining('ワクチン接種予定はまだありません。'), findsOneWidget);
    noSpinner();
    await app.back();
    await app.push('/pets/$id/analysis');
    for (final s in ['体重の記録がまだありません。', '評価：データ不足', 'ワクチン接種予定や接種の履歴がまだありません。']) {
      expect(find.text(s), findsOneWidget, reason: 'E-03 analysis');
    }
    expect(find.textContaining('/ 100点'), findsNothing, reason: 'E-03');
    noSpinner();
    passed('E-03');
  });

  flow('E-16 E-17 E-21 E-10 E-11 E-33 read screens of uA', (app) async {
    await app.signIn('uA');
    expect(find.text('こんにちは、uA-$suffixさん！'), findsOneWidget, reason: 'E-16');
    expect(find.text('未読の通知 6件'), findsOneWidget, reason: 'E-16');
    for (final name in ['P1', 'P2', 'P3']) {
      expect(find.text(name), findsOneWidget, reason: 'E-16 3 pets');
    }
    app.inOrder(['1日超過', '今日', 'あと1日', 'あと30日'], 'E-16');
    expect(find.textContaining('Rabies'), findsNothing, reason: 'E-16');

    // E-17: ホームのペットごとのカード
    Finder summary(String name) => find.ancestor(
      of: find.text(name).first,
      matching: find.byType(AppCard),
    );
    void inCard(String name, String value) => expect(
      find.descendant(of: summary(name), matching: find.textContaining(value)),
      findsOneWidget,
      reason: 'E-17 $name $value',
    );
    inCard('P2', '4.4\u00A0kg');
    inCard('P2', d(0));
    inCard('P2', '前回より +0.2\u00A0kg');
    inCard('P2', '（${d(-10)}）');
    inCard('P2', '症状 ');
    inCard('P1', '健康記録はまだありません。');
    inCard('P3', '健康記録はまだありません。');

    await app.text('P3：V-past');
    expect(app.location, endsWith('/vaccinations'), reason: 'E-16 tap');
    final p3 = app.location.split('/')[2];
    expect(
      find.text('V-past'),
      findsOneWidget,
      reason: 'E-16 vaccinations of P3',
    );
    passed('E-16');
    await app.back();
    // カードの上側は詳細、体重と症状の側は健康記録へ移る
    await app.tap(
      find.descendant(of: summary('P2'), matching: find.textContaining('前回より')),
    );
    expect(app.location, endsWith('/health'), reason: 'E-17 tap');
    final p2 = app.location.split('/')[2];
    expect(p2, isNot(p3));
    for (final date in [d(0), d(-10), d(-20)]) {
      expect(find.text(date), findsOneWidget, reason: 'E-17 records of P2');
    }
    passed('E-17');
    await app.back();

    await app.tab('ペット');
    expect(find.textContaining('歳'), findsNothing, reason: 'E-21 list');
    expect(find.textContaining('か月'), findsNothing, reason: 'E-21 list');
    final p1Card = app.card('P1', AppCard);
    expect(
      find.descendant(of: p1Card, matching: find.text('犬 ・ 柴')),
      findsOneWidget,
      reason: 'E-21 list',
    );
    // 一覧には体重を出さない
    expect(find.textContaining('kg'), findsNothing, reason: 'E-21 list');
    await app.text('P1');
    expect(find.textContaining('1歳'), findsOneWidget, reason: 'E-21');
    expect(find.textContaining('か月'), findsNothing, reason: 'E-21');
    passed('E-21');
    await app.back();

    await app.push('/pets/$p2/analysis');
    void analysisValues(String id) {
      for (final s in [
        '最新',
        '最初の記録からの変化 +0.4\u00A0kg',
        '変化率 +10.0%',
        '記録の一覧（3件）',
        '60 / 100点',
        '評価：注意',
        '対象期間 ${d(-29)} 〜 ${d(0)}',
        '−30点',
        '−10点',
        '体重の変化',
        '症状の頻度',
        'Rabies',
        '推奨（前回の接種の1年後） ${ymd(DateTime.utc(today.year + 1, today.month, today.day))}',
        '前回の接種日 ${d(0)}',
      ]) {
        expect(find.text(s), findsOneWidget, reason: '$id $s');
      }
      expect(
        find.descendant(
          of: find.byType(Figure),
          matching: find.text('4.4\u00A0kg'),
        ),
        findsOneWidget,
        reason: id,
      );
      expect(find.byType(WeightChart), findsOneWidget, reason: id);
      expect(find.textContaining('期限超過'), findsNothing, reason: id);
    }

    expect(find.textContaining('医学的な診断ではありません'), findsOneWidget);
    analysisValues('E-10');
    await app.text('記録の一覧（3件）');
    app.inOrder([
      '${d(0)}　4.4\u00A0kg',
      '${d(-10)}　4.2\u00A0kg',
      '${d(-20)}　4.0\u00A0kg',
    ], 'E-10');
    passed('E-10');
    await app.back();

    await app.push('/pets/$p3/vaccinations');
    app.inOrder(['V-past', 'V-today', 'V-next', 'V-409'], 'E-11');
    for (final (name, label) in [
      ('V-past', '1日超過'),
      ('V-today', '今日'),
      ('V-next', 'あと1日'),
      ('V-409', 'あと30日'),
    ]) {
      expect(
        find.descendant(
          of: app.card(name, AppCard),
          matching: find.text(label),
        ),
        findsOneWidget,
        reason: 'E-11 $name',
      );
    }
    passed('E-11');
    await app.back();

    app.net.analysisDown = true;
    await app.push('/pets/$p2/analysis');
    const down = '分析サービスを利用できません。時間をおいて再度お試しください。';
    expect(find.text(down), findsNWidgets(3), reason: 'E-33');
    await app.push('/pets/$p2/health');
    expect(find.text(d(-20)), findsOneWidget, reason: 'E-33 health works');
    await app.back();
    await app.push('/pets/$p2/vaccinations');
    expect(find.text('Rabies'), findsOneWidget, reason: 'E-33 vaccinations');
    await app.back();
    expect(app.location, endsWith('/analysis'), reason: 'E-33 logged in');
    app.net.analysisDown = false;
    for (var left = 3; left > 0; left--) {
      expect(find.text(down), findsNWidgets(left), reason: 'E-33');
      await app.text('再試行');
    }
    expect(find.text(down), findsNothing, reason: 'E-33');
    analysisValues('E-33');
    passed('E-33');
  });

  flow('E-18 E-19 E-20 notifications', (app) async {
    await app.signIn('uA');
    expect(find.text('未読の通知 6件'), findsOneWidget, reason: 'E-18');
    final list = await app.elsewhere('GET', '/api/v1/notifications') as List;
    await app.elsewhere(
      'PATCH',
      '/api/v1/notifications/${list.first['notificationId']}/read',
    );
    var mark = app.net.calls.length;
    await app.tab('通知');
    expect(
      app.since(mark, 'GET', '/api/v1/notifications'),
      isNotEmpty,
      reason: 'E-18 refetch on selection',
    );
    app.inOrder([for (var i = 1; i <= 6; i++) '通知-$i'], 'E-18');
    for (var i = 1; i <= 6; i++) {
      final card = app.card('通知-$i', AppCard);
      expect(
        find.descendant(of: card, matching: find.text('未読')),
        i == 1 ? findsNothing : findsOneWidget,
        reason: 'E-18 通知-$i',
      );
      expect(find.text('seed-$i'), findsOneWidget, reason: 'E-18 message');
    }
    expect(find.text('${d(0)} 00:30'), findsOneWidget, reason: 'E-18');
    passed('E-18');

    mark = app.net.calls.length;
    final target = find.text('通知-2');
    await app.tester.tap(target);
    await app.tester.tap(target);
    await app.settle();
    final patch = app.since(mark, 'PATCH').toList();
    expect(patch.length, 1, reason: 'E-19 $patch');
    expect(patch.single.status, 200, reason: 'E-19');
    expect(find.text('未読'), findsNWidgets(4), reason: 'E-19');
    await app.tab('ホーム');
    expect(find.text('未読の通知 4件'), findsOneWidget, reason: 'E-19');
    passed('E-19');

    await app.tab('通知');
    mark = app.net.calls.length;
    await app.tap(find.byTooltip('すべて既読にする'));
    final patches = app.since(mark, 'PATCH').toList();
    expect(patches.length, 4, reason: 'E-20 $patches');
    expect(patches.every((c) => c.status == 200), isTrue, reason: 'E-20');
    expect(find.text('未読'), findsNothing, reason: 'E-20');
    expect(find.byTooltip('すべて既読にする'), findsNothing, reason: 'E-20');
    await app.tab('ホーム');
    expect(find.text('未読の通知 0件'), findsOneWidget, reason: 'E-20');
    passed('E-20');
  });

  // 日付選択を開いた状態で、翌日が選べないことを確かめる
  Future<void> tomorrowDisabled(App app, String id) async {
    final picker = find.byType(CalendarDatePicker);
    await app.see(picker);
    final last = app.tester.widget<CalendarDatePicker>(picker).lastDate;
    expect(
      ymd(DateTime.utc(last.year, last.month, last.day)),
      d(0),
      reason: id,
    );
    if (day(1).month == today.month) {
      await app.tap(
        find.descendant(of: picker, matching: find.text('${day(1).day}')),
      );
    }
  }

  Finder inDialog(String text) =>
      find.descendant(of: find.byType(Dialog), matching: find.text(text));

  flow('E-04 E-05 E-07 E-08 E-09 pet and health CRUD', (app) async {
    final t = app.tester;
    await app.signIn('uA');
    final name = 'N' * 50;
    final breed = 'B' * 100;
    const microchip = '123456789012345';
    await app.tab('ペット');
    await app.tap(find.byTooltip('ペット登録'));
    await app.text('うさぎ');
    await app.enter('名前（必須）', name);
    await app.enter('品種', breed);
    await app.tap(
      find.ancestor(of: find.text('生年月日'), matching: find.byType(InkWell)),
    );
    await tomorrowDisabled(app, 'E-04');
    await app.tap(inDialog('OK'));
    expect(find.text(d(0)), findsOneWidget, reason: 'E-04 birth date');
    await app.text('オス');
    await app.enter('登録時の体重', '999.99');
    await app.text('不妊手術済み');
    await app.enter('マイクロチップ番号', microchip);
    var mark = app.net.calls.length;
    await app.text('登録する');
    expect(
      app.since(mark, 'POST', '/api/v1/pets').single.status,
      201,
      reason: 'E-04',
    );
    expect(find.text(name), findsOneWidget, reason: 'E-04 pet list');
    await app.tab('ホーム');
    expect(find.text(name), findsWidgets, reason: 'E-04 home');
    final pets = await app.elsewhere('GET', '/api/v1/pets') as List;
    final id = pets.singleWhere((p) => p['name'] == name)['id'];
    final saved = await app.elsewhere('GET', '/api/v1/pets/$id') as Map;
    expect(
      [
        for (final k in [
          'petType',
          'birthDate',
          'gender',
          'weight',
          'breed',
          'neutered',
          'microchipNumber',
        ])
          saved[k],
      ],
      ['RABBIT', d(0), 'MALE', 999.99, breed, true, microchip],
      reason: 'E-04',
    );
    passed('E-04');

    await app.tab('ペット');
    await app.text(name);
    await app.tap(find.byTooltip('ペット情報を編集'));
    await app.enter('名前（必須）', 'Renamed');
    await app.enter('品種', '');
    await app.tap(find.byTooltip('生年月日をクリア'));
    await app.tap(find.widgetWithText(ChoiceChip, '未設定'));
    await app.enter('登録時の体重', '');
    await app.enter('マイクロチップ番号', '');
    mark = app.net.calls.length;
    await app.text('保存する');
    expect(
      app.since(mark, 'PATCH', '/api/v1/pets/$id').single.status,
      200,
      reason: 'E-05',
    );
    expect(app.location, '/pets/$id', reason: 'E-05');
    // 品種・生年月日・性別・マイクロチップ番号
    expect(find.text('未登録'), findsNWidgets(4), reason: 'E-05');
    expect(find.text('うさぎ'), findsOneWidget, reason: 'E-05');
    expect(find.text('済み'), findsOneWidget, reason: 'E-05');
    await app.text('このペットを削除');
    mark = app.net.calls.length;
    await app.text('キャンセル');
    expect(app.since(mark), isEmpty, reason: 'E-05 cancel');
    await app.text('このペットを削除');
    await app.text('削除する');
    expect(
      app.since(mark, 'DELETE', '/api/v1/pets/$id').single.status,
      200,
      reason: 'E-05',
    );
    expect(find.text('Renamed'), findsNothing, reason: 'E-05 list');
    await app.tab('ホーム');
    expect(find.text('Renamed'), findsNothing, reason: 'E-05 home');
    passed('E-05');

    await app.tab('ペット');
    await app.text('P1');
    final p1 = app.location.split('/').last;
    await app.text('健康記録');
    await app.text('記録を追加');
    expect(find.text(d(0)), findsOneWidget, reason: 'E-07 default date');
    final symptom = 's' * 255;
    final memo = 'm' * 1000;
    await app.enter('体重（任意）', '4.5');
    await app.enter('症状（任意）', symptom);
    await app.enter('メモ（任意）', memo);
    final save = find.widgetWithText(FilledButton, '保存');
    await t.ensureVisible(save);
    await app.frames();
    mark = app.net.calls.length;
    await t.tap(save);
    await t.tap(save);
    await app.settle();
    final posts = app.since(mark, 'POST').toList();
    expect(posts.length, 1, reason: 'E-07 $posts');
    expect(posts.single.status, 201, reason: 'E-07');
    for (final s in [d(0), '4.5\u00A0kg', '症状: $symptom', 'メモ: $memo']) {
      expect(find.text(s), findsOneWidget, reason: 'E-07 listed');
    }
    passed('E-07');

    await app.tap(find.byTooltip('${d(0)}の記録の操作'));
    await app.text('編集');
    await app.text('日付');
    await tomorrowDisabled(app, 'E-08');
    await app.tap(inDialog('OK'));
    expect(find.text(d(0)), findsOneWidget, reason: 'E-08');
    await app.enter('症状（任意）', '');
    await app.enter('メモ（任意）', '');
    await app.enter('体重（任意）', '4.6');
    mark = app.net.calls.length;
    await app.tap(save);
    expect(app.since(mark, 'PATCH').single.status, 200, reason: 'E-08');
    expect(find.text('4.6\u00A0kg'), findsOneWidget, reason: 'E-08');
    expect(find.textContaining('症状: '), findsNothing, reason: 'E-08');
    expect(find.textContaining('メモ: '), findsNothing, reason: 'E-08');
    passed('E-08');

    await app.tap(find.byTooltip('${d(0)}の記録の操作'));
    await app.text('編集');
    final records =
        await app.elsewhere('GET', '/api/v1/pets/$p1/health-records') as List;
    await app.elsewhere(
      'DELETE',
      '/api/v1/health-records/${records.single['healthRecordId']}',
    );
    await app.enter('メモ（任意）', 'kept-input');
    mark = app.net.calls.length;
    await app.tap(save);
    expect(app.since(mark, 'PATCH').single.status, 404, reason: 'E-09');
    expect(find.text('存在しない健康記録です。'), findsOneWidget, reason: 'E-09');
    expect(find.text('kept-input'), findsOneWidget, reason: 'E-09 input');
    await app.tap(find.byType(CloseButton));
    await app.text('破棄する');
    expect(
      find.textContaining('健康記録はまだありません。'),
      findsOneWidget,
      reason: 'E-09',
    );
    expect(find.text('4.6\u00A0kg'), findsNothing, reason: 'E-09');
    passed('E-09');
  });

  flow('E-12 E-13 E-14 E-15 vaccination changes', (app) async {
    await app.signIn('uA');
    await app.tab('ペット');
    await app.text('P3');
    final p3 = app.location.split('/').last;
    await app.push('/pets/$p3/vaccinations');
    Finder inCard(String name, String text) =>
        find.descendant(of: app.card(name, AppCard), matching: find.text(text));
    Future<List<dynamic>> server() async =>
        await app.elsewhere('GET', '/api/v1/pets/$p3/vaccinations') as List;
    Future<Map<dynamic, dynamic>?> one(String name) async =>
        (await server()).where((v) => v['vaccineName'] == name).firstOrNull
            as Map?;
    double headerTop(String text) => app.top(find.text(text));

    final name = 'V' * 100;
    await app.text('予定を追加');
    expect(find.text(d(0)), findsOneWidget, reason: 'E-12 default date');
    await app.enter('ワクチン名（必須）', name);
    var mark = app.net.calls.length;
    await app.text('登録');
    expect(app.since(mark, 'POST').single.status, 201, reason: 'E-12');
    expect(inCard(name, '今日'), findsOneWidget, reason: 'E-12');
    passed('E-12');

    await app.tap(inCard('V-today', '接種完了'));
    await tomorrowDisabled(app, 'E-13');
    await app.tap(inDialog('接種完了'));
    expect(inCard('V-today', '接種日 ${d(0)}'), findsOneWidget, reason: 'E-13');
    expect(
      app.top(find.text('V-today')),
      greaterThan(headerTop('完了')),
      reason: 'E-13 completed section',
    );
    passed('E-13');

    await app.tap(find.byTooltip('V-nextの操作'));
    await app.tap(find.widgetWithText(PopupMenuItem<VoidCallback>, '中止'));
    await app.text('中止する');
    expect((await one('V-next'))!['status'], 'CANCELLED', reason: 'E-14');
    await app.tap(inCard('V-next', '再登録'));
    final picker = find.byType(CalendarDatePicker);
    if (day(5).month != today.month) {
      await app.tap(find.byTooltip('来月'));
    }
    await app.tap(
      find.descendant(of: picker, matching: find.text('${day(5).day}')),
    );
    await app.tap(inDialog('再登録'));
    final again = (await one('V-next'))!;
    expect(again['status'], 'SCHEDULED', reason: 'E-14');
    expect(again['scheduledDate'], d(5), reason: 'E-14');
    expect(inCard('V-next', dueLabel(ja, 5)), findsOneWidget, reason: 'E-14');
    await app.tap(find.byTooltip('V-nextの操作'));
    await app.tap(find.widgetWithText(PopupMenuItem<VoidCallback>, '削除'));
    await app.text('削除する');
    expect(await one('V-next'), isNull, reason: 'E-14 api');
    expect(find.text('V-next'), findsNothing, reason: 'E-14 app');
    passed('E-14');

    expect(inCard('V-409', 'あと30日'), findsOneWidget, reason: 'E-15');
    final target = (await one('V-409'))!;
    await app.elsewhere(
      'PATCH',
      '/api/v1/vaccinations/${target['vaccinationId']}/complete',
      {'completedDate': d(0)},
    );
    await app.tap(find.byTooltip('V-409の操作'));
    await app.tap(find.widgetWithText(PopupMenuItem<VoidCallback>, '中止'));
    mark = app.net.calls.length;
    await app.text('中止する');
    expect(app.since(mark, 'PATCH').single.status, 409, reason: 'E-15');
    expect(find.text('現在の状態では変更できません。'), findsOneWidget, reason: 'E-15');
    expect(inCard('V-409', '接種日 ${d(0)}'), findsOneWidget, reason: 'E-15');
    expect(app.top(find.text('V-409')), greaterThan(headerTop('完了')));
    passed('E-15');
  });

  flow('E-06 E-28 E-22 ownership, permission, token refresh', (app) async {
    await app.signIn('uA');
    final issued = app.net.issuedAt!;
    var mark = app.net.calls.length;
    const notOwner = '飼い主が異なります。';
    const noPet = '存在しないペット、または他のユーザーのペットです。';
    for (final (path, message, count) in [
      ('', notOwner, 1),
      ('/edit', notOwner, 1),
      ('/health', noPet, 1),
      ('/vaccinations', noPet, 1),
      ('/analysis', noPet, 3),
    ]) {
      await app.push('/pets/$otherPetId$path');
      expect(find.text(message), findsNWidgets(count), reason: 'E-06 $path');
      expect(find.text('再試行'), findsNWidgets(count), reason: 'E-06 $path');
      expect(find.textContaining('B-secret'), findsNothing, reason: 'E-06');
      await app.back();
    }
    expect(app.location, '/home', reason: 'E-06 logged in');
    expect(
      app.since(mark, 'POST', '/api/v1/auth/refresh'),
      isEmpty,
      reason: 'E-06',
    );
    passed('E-06');

    await app.tap(find.byTooltip('アカウントメニュー'));
    expect(find.text('ログアウト'), findsOneWidget);
    expect(find.text('ユーザー管理'), findsNothing, reason: 'E-28');
    await app.back();
    await app.push('/admin/users');
    expect(app.location, '/home', reason: 'E-28');
    expect(
      app.net.calls.where((c) => c.path.startsWith('/api/v1/admin')),
      isEmpty,
      reason: 'E-28',
    );
    passed('E-28');

    expect(app.net.issuedAt, issued, reason: 'E-22 no refresh yet');
    final old = app.net.refreshToken!;
    final left =
        const Duration(seconds: 65) - DateTime.now().difference(issued);
    if (!left.isNegative) await Future<void>.delayed(left);
    mark = app.net.calls.length;
    await app.resume();
    final calls = app.since(mark).toList();
    final expired = calls.where((c) => c.status == 401).toList();
    final refresh = calls.where((c) => c.path == '/api/v1/auth/refresh');
    expect(expired.length, greaterThanOrEqualTo(3), reason: 'E-22 $calls');
    expect(expired.every((c) => c.code == 'AUTH-001'), isTrue, reason: 'E-22');
    expect(refresh.length, 1, reason: 'E-22 $calls');
    expect(refresh.single.status, 200, reason: 'E-22');
    for (final c in expired) {
      expect(
        calls.where(
          (r) => r.method == c.method && r.path == c.path && r.status == 200,
        ),
        isNotEmpty,
        reason: 'E-22 resent ${c.path}',
      );
    }
    expect(calls.length, expired.length * 2 + 1, reason: 'E-22 $calls');
    expect(app.location, '/home', reason: 'E-22');
    debugPrint('E2E NOTE E-22 401=${expired.length} total=${calls.length}');

    final reuse = await direct(
      'POST',
      '/api/v1/auth/refresh',
      body: {'refreshToken': old},
    );
    expect(reuse.statusCode, 401, reason: 'E-22');
    expect(reuse.data['code'], 'AUTH-003', reason: 'E-22');
    mark = app.net.calls.length;
    await app.resume();
    expect(app.since(mark), isNotEmpty, reason: 'E-22');
    expect(
      app.since(mark).every((c) => c.status == 200),
      isTrue,
      reason: 'E-22 keeps working ${app.since(mark).toList()}',
    );
    expect(app.location, '/home', reason: 'E-22');
    passed('E-22');
  });

  final ownData = <Finder>[
    find.textContaining('uA-$suffix'),
    for (final name in ['P1', 'P2', 'P3']) find.textContaining(name),
    for (final name in ['V-past', 'V-today', 'V-409', 'Rabies'])
      find.textContaining(name),
    find.textContaining('seed-'),
  ];
  void noDataOfA(String id) {
    for (final finder in ownData) {
      expect(finder, findsNothing, reason: '$id data of uA on a frame');
    }
  }

  // uB でログインし、途中のすべてのフレームで uA のデータが無いことを確かめる
  Future<void> loginB(App app, String id) async {
    await app.enter('メールアドレス', email('uB'));
    await app.enter('パスワード', password);
    await app.tester.tap(find.widgetWithText(FilledButton, 'ログイン'));
    void check() => noDataOfA(id);
    await app.until(
      () => find.text('こんにちは、uB-$suffixさん！').evaluate().isNotEmpty,
      'home of uB',
      everyFrame: check,
    );
    await app.settle();
    check();
  }

  flow('E-25 late responses of the previous user', (app) async {
    await app.signIn('uA');
    final pets = await app.elsewhere('GET', '/api/v1/pets') as List;
    final p2 = pets.singleWhere((p) => p['name'] == 'P2')['id'];
    await app.tab('ペット');
    final petHold = app.net.hold('/api/v1/pets/$p2');
    final noticeHold = app.net.hold('/api/v1/notifications');
    // 保留中は応答待ちが残るので settle を使わない
    Future<void> tapOnly(Finder finder) async {
      await app.see(finder);
      await app.tester.tap(finder.first);
      await app.frames();
    }

    final nav = find.byType(NavigationBar);
    await tapOnly(find.descendant(of: nav, matching: find.text('通知')));
    await tapOnly(find.descendant(of: nav, matching: find.text('ペット')));
    await tapOnly(find.text('P2'));
    await app.frames(1000);
    expect(app.location, '/pets/$p2', reason: 'E-25');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('再試行'), findsNothing, reason: 'E-25');
    expect(find.text('未登録'), findsNothing, reason: 'E-25');
    expect(petHold.taken && noticeHold.taken, isTrue, reason: 'E-25 held');

    await app.tester.binding.handlePopRoute();
    await app.frames();
    await tapOnly(find.descendant(of: nav, matching: find.text('ホーム')));
    await tapOnly(find.byTooltip('アカウントメニュー'));
    await tapOnly(find.text('ログアウト'));
    await tapOnly(find.widgetWithText(FilledButton, 'ログアウト'));
    await app.see(find.widgetWithText(FilledButton, 'ログイン'));
    await app.enter('メールアドレス', email('uB'));
    await app.enter('パスワード', password);
    await tapOnly(find.widgetWithText(FilledButton, 'ログイン'));
    await app.see(find.text('こんにちは、uB-$suffixさん！'));
    await app.until(() => app.net.pending == 2, 'uB loaded');
    await app.frames();
    expect(petHold.delivered || noticeHold.delivered, isFalse);

    petHold.gate.complete();
    noticeHold.gate.complete();
    for (var i = 0; i < 40; i++) {
      await app.tester.pump(const Duration(milliseconds: 50));
      noDataOfA('E-25');
    }
    expect(petHold.delivered && noticeHold.delivered, isTrue, reason: 'E-25');
    void onlyB() {
      noDataOfA('E-25');
      expect(find.byType(SnackBar), findsNothing, reason: 'E-25 no message');
      expect(find.text('ログイン状態が変わりました。'), findsNothing, reason: 'E-25');
    }

    onlyB();
    expect(find.text('B-secret'), findsWidgets, reason: 'E-25');
    expect(find.text('未読の通知 1件'), findsOneWidget, reason: 'E-25');
    await app.tab('ペット');
    onlyB();
    await app.tab('通知');
    onlyB();
    expect(find.text('B-notice'), findsOneWidget, reason: 'E-25');
    await app.tab('ホーム');
    expect(app.location, '/home', reason: 'E-25 logged in');
    passed('E-25');
  });

  flow('E-24 logout and account switch', (app) async {
    await app.signIn('uA');
    await app.tab('ペット');
    await app.tab('通知');
    await app.tab('ホーム');
    await app.tap(find.byTooltip('アカウントメニュー'));
    await app.text('ログアウト');
    var mark = app.net.calls.length;
    await app.text('キャンセル');
    expect(app.since(mark), isEmpty, reason: 'E-24 cancel');
    expect(app.location, '/home', reason: 'E-24 cancel');
    await app.logout();
    expect(app.location, '/login', reason: 'E-24');
    const storage = FlutterSecureStorage();
    expect(await storage.read(key: 'refreshToken'), isNull, reason: 'E-24');
    await loginB(app, 'E-24');
    final revoke = app.since(mark, 'POST', '/api/v1/auth/logout').single;
    final login = app.since(mark, 'POST', '/api/v1/auth/login').single;
    expect(revoke.status, 200, reason: 'E-24');
    expect(
      app.net.calls.indexOf(revoke),
      lessThan(app.net.calls.indexOf(login)),
      reason: 'E-24 logout before login of uB',
    );
    expect(app.location, '/home', reason: 'E-24');

    Future<void> visitB() async {
      expect(find.text('B-secret'), findsWidgets, reason: 'E-24 home');
      expect(find.text('未読の通知 1件'), findsOneWidget, reason: 'E-24');
      await app.tab('ペット');
      noDataOfA('E-24');
      expect(find.text('B-secret'), findsOneWidget, reason: 'E-24 pets');
      await app.tab('通知');
      noDataOfA('E-24');
      expect(find.text('B-notice'), findsOneWidget, reason: 'E-24');
      await app.tab('ホーム');
    }

    await visitB();
    await app.logout();
    mark = app.net.calls.length;
    await loginB(app, 'E-24');
    await app.tab('ペット');
    expect(find.text('B-secret'), findsOneWidget, reason: 'E-24 re-login');
    expect(find.text('再試行'), findsNothing, reason: 'E-24 re-login');
    expect(
      app.since(mark, 'GET', '/api/v1/pets').last.status,
      200,
      reason: 'E-24',
    );
    passed('E-24');
  });

  flow('E-29 E-30 E-31 user management', (app) async {
    // 直接呼び出しのトークンも 1 分で切れるので、その都度ログインする
    Future<Map<dynamic, dynamic>> user(String name) async {
      final response = await direct(
        'GET',
        '/api/v1/admin/users?keyword=${Uri.encodeQueryComponent(email(name))}',
        token: await directLogin('adm2'),
      );
      expect(response.statusCode, 200);
      return (response.data['data']['content'] as List).single as Map;
    }

    Future<void> setRole(int id, String role) async {
      final response = await direct(
        'PATCH',
        '/api/v1/admin/users/$id/role',
        token: await directLogin('adm2'),
        body: {'role': role},
      );
      expect(response.statusCode, 200);
    }

    await app.signIn('adm');
    await app.tap(find.byTooltip('アカウントメニュー'));
    await app.text('ユーザー管理');
    final cards = find.byType(AppCard);
    expect(cards, findsNWidgets(20), reason: 'E-29 unfiltered');

    final field = find.byType(TextField);
    Future<void> search(String keyword) async {
      // 検索の確定でフォーカスが外れるため、毎回タップしてから入力する
      await app.tap(field);
      await app.tester.enterText(field, keyword);
      await app.tester.testTextInput.receiveAction(TextInputAction.search);
      await app.settle();
    }

    final page = 'app-page-$suffix';
    String nickname(int i) => '$page-${'$i'.padLeft(2, '0')}';
    Iterable<String> nicknames(int from, int to) => [
      for (var i = from; i <= to; i++) nickname(i),
    ];
    await search(page);
    expect(find.text('該当 25名'), findsOneWidget, reason: 'E-29');
    expect(find.text('1 / 2'), findsOneWidget, reason: 'E-29');
    expect(cards, findsNWidgets(20), reason: 'E-29');
    app.inOrder([...nicknames(1, 20)], 'E-29');
    await app.text('次へ');
    expect(find.text('2 / 2'), findsOneWidget, reason: 'E-29');
    expect(cards, findsNWidgets(5), reason: 'E-29');
    app.inOrder([...nicknames(21, 25)], 'E-29');

    var mark = app.net.calls.length;
    await app.tap(find.byTooltip('絞り込み'));
    await app.tap(find.widgetWithText(ChoiceChip, '停止中'));
    await app.text('閉じる');
    final filtered = app.since(mark, 'GET').last;
    expect(filtered.query['status'], 'SUSPENDED', reason: 'E-29');
    expect(filtered.query['page'], '0', reason: 'E-29');
    expect(cards, findsOneWidget, reason: 'E-29 filter');
    expect(find.text(nickname(3)), findsOneWidget, reason: 'E-29 filter');
    await app.tap(find.byTooltip('状態の絞り込みを解除'));

    await search('nobody-$suffix');
    expect(find.text('該当するユーザーはいません。'), findsOneWidget, reason: 'E-29');
    await search(email('adm'));
    expect(cards, findsOneWidget, reason: 'E-29 own');
    expect(find.text('adm-$suffix（自分）'), findsOneWidget, reason: 'E-29');
    expect(find.byType(PopupMenuButton<VoidCallback>), findsNothing);
    passed('E-29');

    await search(page);
    final firstRefresh = (await direct(
      'POST',
      '/api/v1/auth/login',
      body: {'email': email('page-01'), 'password': password},
    )).data['data']['refreshToken'];

    // メニューを開いて確認ダイアログを出し、対象の表示を確かめる
    Future<void> open(int i, String item) async {
      await app.tap(find.byTooltip('${nickname(i)}の操作'));
      await app.text(item);
      final target =
          '対象：${nickname(i)}（${email('page-${'$i'.padLeft(2, '0')}')}）';
      expect(find.text(target), findsOneWidget, reason: 'E-30 dialog');
    }

    void label(int i, String text) => expect(
      find.descendant(
        of: app.card(nickname(i), AppCard),
        matching: find.text(text),
      ),
      findsOneWidget,
      reason: 'E-30 card $i $text',
    );

    mark = app.net.calls.length;
    await open(1, 'アカウントを停止');
    await app.text('キャンセル');
    expect(app.since(mark), isEmpty, reason: 'E-30 cancel');
    await open(1, 'アカウントを停止');
    await app.text('停止する');
    expect((await user('page-01'))['status'], 'SUSPENDED', reason: 'E-30');
    final rejected = await direct(
      'POST',
      '/api/v1/auth/refresh',
      body: {'refreshToken': firstRefresh},
    );
    expect(rejected.statusCode, 401, reason: 'E-30');
    expect(rejected.data['code'], 'AUTH-003', reason: 'E-30');
    label(1, '一般ユーザー・停止中');
    await open(1, '停止を解除');
    await app.text('停止解除');
    expect((await user('page-01'))['status'], 'ACTIVE', reason: 'E-30');
    label(1, '一般ユーザー・利用中');
    await open(2, 'システム管理者に変更');
    await app.text('変更する');
    expect((await user('page-02'))['role'], 'ROLE_SYSTEM_ADMIN');
    label(2, 'システム管理者・利用中');
    await open(2, '一般ユーザーに変更');
    await app.text('変更する');
    expect((await user('page-02'))['role'], 'ROLE_USER', reason: 'E-30');
    label(2, '一般ユーザー・利用中');
    passed('E-30');

    final admId = (await user('adm'))['userId'] as int;
    await setRole(admId, 'ROLE_USER');
    try {
      mark = app.net.calls.length;
      await app.pull();
      // 期限切れなら、403 の前に 401 と再発行が 1 回入る
      final calls = app.since(mark).toList();
      debugPrint('E2E NOTE E-31 $calls');
      expect(calls.last.status, 403, reason: 'E-31');
      expect(find.text('アクセス権限がありません。'), findsOneWidget, reason: 'E-31');
      expect(app.location, '/admin/users', reason: 'E-31 logged in');
      await app.frames(2000);
      expect(app.since(mark).length, calls.length, reason: 'E-31 after 403');
      // 上の条件をすべて確かめた後で、利用者の一覧が残っていないことを見る
      expect(cards, findsNothing, reason: 'E-31 user cards');
    } finally {
      await setRole(admId, 'ROLE_SYSTEM_ADMIN');
    }
    passed('E-31');
  });

  flow('E-32 session ended by the server', (app) async {
    final adm2 = await directLogin('adm2');
    await app.signIn('uS');
    final users = await direct(
      'GET',
      '/api/v1/admin/users?keyword=${Uri.encodeQueryComponent(email('uS'))}',
      token: adm2,
    );
    final id = (users.data['data']['content'] as List).single['userId'];
    final suspend = await direct(
      'PATCH',
      '/api/v1/admin/users/$id/suspend',
      token: adm2,
    );
    expect(suspend.statusCode, 200);
    final mark = app.net.calls.length;
    await app.tab('通知');
    // 通知タブは開くたびに取り直す。通信がなければ引っ張って更新する
    if (app.since(mark).isEmpty) {
      debugPrint('E2E NOTE E-32 tab selection sent no request, pulling');
      await app.pull();
    }
    final calls = app.since(mark).toList();
    debugPrint('E2E NOTE E-32 $calls');
    final refresh = app.since(mark, 'POST', '/api/v1/auth/refresh');
    expect(refresh.length, 1, reason: 'E-32 $calls');
    expect(refresh.single.status, 401, reason: 'E-32');
    expect(refresh.single.code, 'AUTH-003', reason: 'E-32');
    expect(
      calls.where((c) => c != refresh.single).every((c) => c.status == 401),
      isTrue,
      reason: 'E-32 $calls',
    );
    expect(app.location, '/login', reason: 'E-32');
    expect(find.text('ログインの有効期限が切れました。もう一度ログインしてください。'), findsOneWidget);
    await app.frames(2000);
    expect(app.since(mark).length, calls.length, reason: 'E-32 no loop');
    expect(
      await const FlutterSecureStorage().read(key: 'refreshToken'),
      isNull,
      reason: 'E-32',
    );
    await app.login('uS');
    expect(find.text('利用停止中のアカウントです。'), findsOneWidget, reason: 'E-32');
    expect(app.location, '/login', reason: 'E-32');
    passed('E-32');
  });
}
