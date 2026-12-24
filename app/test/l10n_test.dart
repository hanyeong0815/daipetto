// 多言語対応（日本語が既定・韓国語）。
import 'dart:convert';
import 'dart:io';

import 'package:daipetto/core/api/api_exception.dart';
import 'package:daipetto/core/api/server_error_text.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:daipetto/core/router/app_router.dart';
import 'package:daipetto/features/auth/legal_text_ja.dart';
import 'package:daipetto/features/auth/legal_text_ko.dart';
import 'package:daipetto/features/notifications/notification_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_test.dart' show pumpApp, tap;
import 'support.dart';

final ko = lookupAppLocalizations(const Locale('ko'));

/// ひらがな・カタカナ・漢字・全角の記号。
final japanese = RegExp(r'[\u3000-\u30ff\u3400-\u9fff\uff00-\uffef]');

const spring = '../spring-api/src/main/java/koh/portfolio/springapi';

Iterable<String> javaSources() =>
    Directory(spring)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.java'))
        .map((f) => f.readAsStringSync());

Map<String, dynamic> arb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

AppNotification notification(String message, {String title = 'ワクチン接種予定'}) =>
    AppNotification(
      id: 1,
      title: title,
      message: message,
      isRead: false,
      createdAt: '2026-05-20T10:00:00+09:00',
    );

const reminder = 'モモの狂犬病接種予定日（2026-05-27）が近づいています。';

const analysis = '/api/v1/analysis/pets/1';

/// 利用者が入力する値は、画面の日本語の検査に掛からないように韓国語にする。
FakeAdapter server({String role = 'ROLE_SYSTEM_ADMIN'}) => FakeAdapter(
  (r) => switch (r.path) {
    '/api/v1/users/me' => ok({
      'userId': 1,
      'email': 'a@example.com',
      'nickname': '아주 긴 닉네임을 가진 보호자',
      'role': role,
      'status': 'ACTIVE',
    }),
    '/api/v1/pets' => ok([
      {'id': 1, 'name': '모모', 'petType': 'HAMSTER', 'weight': 4.3},
      for (var i = 2; i <= 5; i++) {'id': i, 'name': '콩$i', 'petType': 'OTHER'},
    ]),
    '/api/v1/pets/1' => ok({
      'id': 1,
      'name': '모모',
      'petType': 'DOG',
      'birthDate': '2020-01-15',
      'gender': 'FEMALE',
      'weight': 4.3,
    }),
    '/api/v1/pets/1/health-records' => ok([
      {
        'healthRecordId': 1,
        'recordedDate': '2026-05-01',
        'weight': 4.3,
        'symptom': '기침',
        'memo': '메모',
      },
      {'healthRecordId': 2, 'recordedDate': '2026-04-01', 'weight': 4.0},
    ]),
    '/api/v1/pets/1/vaccinations' => ok([
      for (final (id, status, date) in [
        (1, 'SCHEDULED', '2020-01-01'),
        (2, 'COMPLETED', '2020-01-01'),
        (3, 'CANCELLED', '2030-01-01'),
      ])
        {
          'vaccinationId': id,
          'vaccineName': '광견병 종합 백신',
          'scheduledDate': date,
          'completedDate': status == 'COMPLETED' ? date : null,
          'status': status,
        },
    ]),
    '/api/v1/notifications' => ok([
      {
        'notificationId': 1,
        'title': 'ワクチン接種予定',
        'message': '모모の광견병接種予定日（2026-05-27）が近づいています。',
        'isRead': false,
        'createdAt': '2026-05-20T10:00:00+09:00',
      },
    ]),
    '$analysis/weight' => ok({
      'points': [
        {'date': '2026-05-01', 'weight': 4.3},
        {'date': '2026-05-10', 'weight': 4.5},
      ],
      'summary': {'latest': 4.5, 'change': 0.2, 'changeRate': 4.7},
    }),
    '$analysis/health-score' => ok({
      'score': 75,
      'grade': 'CAUTION',
      'period': {'from': '2026-04-11', 'to': '2026-05-10'},
      'factors': [
        {
          'type': 'WEIGHT_CHANGE',
          'evaluated': true,
          'penalty': 15,
          'value': 5.0,
        },
        {'type': 'SYMPTOM_FREQUENCY', 'evaluated': false, 'penalty': 0},
      ],
    }),
    '$analysis/vaccination/next' => ok({
      'items': [
        {
          'vaccineName': '광견병',
          'nextDate': '2020-01-01',
          'lastCompletedDate': '2019-01-01',
          'source': 'RECOMMENDED',
          'overdue': true,
          'daysUntil': -10,
        },
      ],
    }),
    '/api/v1/admin/users' => ok({
      'content': [
        {
          'userId': 2,
          'email': 'long-address-for-layout@example.com',
          'nickname': '다른 사용자',
          'role': 'ROLE_USER',
          'status': 'SUSPENDED',
          'createdAt': '2026-05-01T10:00:00+09:00',
        },
      ],
      'totalElements': 21,
      'totalPages': 2,
    }),
    _ => tokens(1),
  },
);

/// 画面に出ている文言（ツールチップと読み上げ用を含む）に日本語が残っていないこと。
/// 規約の［ ］は運営者が記入する欄なので除く。
void expectNoJapanese(WidgetTester tester, String where) {
  final shown = [
    for (final w in tester.widgetList<RichText>(find.byType(RichText)))
      w.text.toPlainText(),
    for (final w in tester.widgetList<Tooltip>(find.byType(Tooltip)))
      w.message ?? '',
    for (final w in tester.widgetList<Semantics>(find.byType(Semantics))) ...[
      w.properties.label ?? '',
    ],
  ];
  expect(shown, isNotEmpty, reason: where);
  for (final text in shown) {
    expect(
      japanese.hasMatch(text.replaceAll(RegExp('［[^］]*］'), '')),
      isFalse,
      reason: '$where: $text',
    );
  }
}

/// 表示中の画面に、はみ出しと日本語が無いことを、通常の高さと全体が入る高さで確かめる。
Future<void> check(WidgetTester tester, String where, [String? text]) async {
  for (final height in [640.0, 5000.0]) {
    tester.view.physicalSize = Size(360, height);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$where $height');
    expectNoJapanese(tester, where);
  }
  // 全体が入る高さで見えること（別の画面や空の画面を合格にしない）
  if (text != null) expect(find.text(text), findsWidgets, reason: where);
  tester.view.physicalSize = const Size(360, 640);
  await tester.pumpAndSettle();
}

void useLocale(WidgetTester tester, Locale locale, [Locale? second]) {
  tester.platformDispatcher.localesTestValue = [locale, ?second];
}

/// 文字の拡大が、2桁の日付が欠けない範囲に抑えられていることを確かめて閉じる。
Future<void> closeDatePicker(WidgetTester tester) async {
  final dialog = tester.element(find.byType(DatePickerDialog));
  expect(MediaQuery.textScalerOf(dialog).scale(10), 13);
  Navigator.of(dialog).pop();
  await tester.pumpAndSettle();
}

void main() {
  test('両方の ARB は同じキーと差し込み項目を持つ', () {
    final a = arb('ja'), b = arb('ko');
    Set<String> keys(Map<String, dynamic> m) =>
        m.keys.where((k) => !k.startsWith('@')).toSet();
    Set<String> holders(Object? text) => {
      for (final m in RegExp(r'\{(\w+)\}').allMatches(text! as String)) m[1]!,
    };
    expect(keys(b), keys(a));
    for (final key in keys(a)) {
      expect(holders(b[key]), holders(a[key]), reason: key);
      expect((b[key] as String).trim(), isNotEmpty, reason: key);
      expect(japanese.hasMatch(b[key] as String), isFalse, reason: key);
      // 助詞の併記は使わず、言い換える
      expect(b[key], isNot(matches(r'[을를은는이가과와]\(|\(으\)')), reason: key);
    }
  });

  test('規約の翻訳は、条の数と、条ごとの記入欄の数が日本語版と同じ', () {
    for (final (a, b) in [(jaTerms, koTerms), (jaPrivacy, koPrivacy)]) {
      expect(b.length, a.length);
      List<int> blanks(List<(String, String)> sections) => [
        for (final (_, body) in sections)
          RegExp('［[^］]*］').allMatches(body).length,
      ];
      expect(blanks(b), blanks(a));
    }
  });

  test('lib/ の日本語は、言語ファイルとコメントと次の例外だけ', () {
    const allowed = {
      // 全角の数字と小数点を半角にする変換の対象
      'lib/features/pets/pet_format.dart': [
        "RegExp('[０-９]')",
        "RegExp('[．。]')",
      ],
      // ビルド設定の不備を開発者に知らせる文言（MaterialApp より前に出る）
      'lib/core/config/app_config.dart': ['API_BASE_URL'],
      // 開発者向けの例外。画面には出さない
      'lib/core/date/jst.dart': ['FormatException('],
    };
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => (f, f.path.replaceAll(r'\', '/')))
        .where(
          (e) =>
              e.$2.endsWith('.dart') &&
              !e.$2.startsWith('lib/l10n/') &&
              !e.$2.contains('/legal_text_'),
        );
    for (final (file, path) in files) {
      for (final line in file.readAsLinesSync()) {
        final code = line.replaceFirst(RegExp(r'(?<!:)//.*'), '');
        if (!japanese.hasMatch(code)) continue;
        expect(
          allowed[path]?.any(code.contains) ?? false,
          isTrue,
          reason: '$path: $line',
        );
      }
    }
  });

  group('サーバーのエラー', () {
    final jaTexts = arb('ja'), koTexts = arb('ko');

    test('サーバーのすべての code に韓国語がある', () {
      final errors = [
        for (final source in javaSources()) ...[
          // ErrorCode の定義と、例外ハンドラーが直接書く応答
          for (final m in RegExp(
            r'\w+\("([A-Z]+-\d{3})",\s*"([^"]+)"',
          ).allMatches(source))
            (m[1]!, m[2]!),
          for (final m in RegExp(
            r'ApiResponse\.error\("([A-Z]+-\d{3})",\s*"([^"]+)"',
          ).allMatches(source))
            (m[1]!, m[2]!),
        ],
      ];
      expect(errors.length, greaterThan(30));
      for (final (code, message) in errors) {
        expect(serverErrorText(ja, code, message), message);
        expect(
          serverErrorText(ko, code, message),
          // 同じ意味の日本語と同じキーの訳であること。
          // サーバーの文言が変わったら、日本語の ARB と訳を見直す
          isIn([
            for (final MapEntry(:key, :value) in jaTexts.entries)
              if (value == message) koTexts[key],
          ]),
          reason: code,
        );
      }
    });

    test('入力エラーの項目ごとの文言も韓国語にする', () {
      final messages = {
        for (final source in javaSources())
          for (final m in RegExp(r'message = "([^"]+)"').allMatches(source))
            m[1]!,
      }..remove('Refresh Tokenを入力してください。'); // 画面には出ない
      expect(messages, isNotEmpty);
      for (final message in messages) {
        expect(
          serverErrorText(ko, 'VALIDATION-001', message),
          isNot(ko.checkInput),
          reason: message,
        );
      }
      expect(
        serverErrorText(ko, 'VALIDATION-001', 'must not be blank'),
        ko.checkInput,
      );
    });

    test('知らない code は一般的な文言、日本語はサーバーのまま', () {
      const error = ApiException('新しいエラーです。', code: 'NEW-001');
      expect(error.message(ko), ko.errorUnknown);
      expect(error.message(ja), '新しいエラーです。');
      expect(const ApiException('文言だけ').message(ko), ko.errorUnknown);
    });
  });

  group('接種リマインダー', () {
    test('サーバーの形式を韓国語にする（件名も）', () {
      final source = File(
        '$spring/application/vaccination/service/'
        'SendVaccinationRemindersService.java',
      ).readAsStringSync();
      final format = RegExp(r'"([^"]+)"\.formatted\(').firstMatch(source)![1]!;
      expect(ja.reminderMessage('%s', '%s', '%s'), format);
      expect(
        File('$spring/domain/notification/model/NotificationType.java')
            .readAsStringSync(),
        contains('VACCINATION("${ja.reminderTitle}")'),
      );

      var message = format;
      for (final value in ['モモ', '狂犬病', '2026-05-27']) {
        message = message.replaceFirst('%s', value);
      }
      final text = localizedNotification(ko, notification(message));
      expect(text.title, ko.reminderTitle);
      expect(text.message, ko.reminderMessage('モモ', '狂犬病', '2026-05-27'));
    });

    test('分け方が一つに決まらない文や別の形は、そのまま出す', () {
      for (final message in [
        'うちのモモの狂犬病接種予定日（2026-05-27）が近づいています。',
        'モモの秋の混合接種予定日（2026-05-27）が近づいています。',
        '狂犬病接種予定日（2026-05-27）が近づいています。',
        'モモの狂犬病接種予定日（明日）が近づいています。',
        '$reminderお忘れなく。',
      ]) {
        expect(
          localizedNotification(ko, notification(message)).message,
          message,
        );
      }
      final other = localizedNotification(
        ko,
        notification(reminder, title: 'お知らせ'),
      );
      expect(other.title, 'お知らせ');
      expect(
        localizedNotification(ja, notification(reminder)).message,
        reminder,
      );
    });
  });

  testWidgets('韓国語の端末では、主な画面が文字サイズ2倍でも韓国語ではみ出さない', (tester) async {
    useLocale(tester, const Locale('ko', 'KR'));
    await pumpApp(tester, server(), refreshToken: 'refresh0', textScale: 2);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    ).read(routerProvider);

    for (final (path, title) in [
      ('/home', ko.myPets),
      ('/pets', ko.navPets),
      ('/notifications', ko.reminderMessage('모모', '광견병', '2026-05-27')),
      ('/settings', ko.settings),
      ('/settings/withdrawal', ko.withdrawalErasedHeading),
      ('/terms', koLegalNotice),
      ('/privacy', koLegalNotice),
      ('/admin/users', ko.userManagement),
      ('/pets/1', ko.deletePet),
      ('/pets/1/health', ko.addRecord),
      ('/pets/1/vaccinations', ko.addSchedule),
      ('/pets/1/analysis', ko.healthScore),
      ('/pets/new', ko.petNewTitle),
      ('/pets/1/edit', ko.petEditTitle),
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      await check(tester, path, title);
    }

    router.go('/pets/new');
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(FilledButton, ko.register));
    await check(tester, '入力エラー');
    await tap(tester, find.text(ko.birthDate));
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await check(tester, '日付選択');
    await closeDatePicker(tester);

    router.go('/admin/users');
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip(ko.filter));
    await check(tester, '絞り込み');
    await tap(tester, find.text(ko.close));
    await tap(tester, find.byTooltip(ko.userActions('다른 사용자')));
    await tap(tester, find.text(ko.changeRoleMenu(ko.roleAdmin)));
    await check(tester, '確認ダイアログ');
    await tap(tester, find.text(ko.cancel));

    router.go('/pets/1/health');
    await tester.pumpAndSettle();
    await tap(tester, find.text(ko.addRecord));
    await tap(tester, find.byIcon(Icons.calendar_today));
    await closeDatePicker(tester);
    await tap(tester, find.widgetWithText(FilledButton, ko.save));
    await check(tester, '健康記録の入力');
  });

  testWidgets('韓国語のログイン・会員登録・接続エラー', (tester) async {
    useLocale(tester, const Locale('ko', 'KR'));
    await pumpApp(tester, FakeAdapter(offline), textScale: 2);
    await tap(tester, find.widgetWithText(FilledButton, ko.login));
    await check(tester, 'ログイン');
    await tap(tester, find.text(ko.toRegister));
    await tap(tester, find.widgetWithText(FilledButton, ko.registerSubmit));
    await check(tester, '会員登録');
  });

  testWidgets('韓国語の起動時の接続エラー', (tester) async {
    useLocale(tester, const Locale('ko', 'KR'));
    await pumpApp(
      tester,
      FakeAdapter(offline),
      refreshToken: 'refresh0',
      textScale: 2,
    );
    expect(find.text(ko.errorConnection), findsOneWidget);
    await check(tester, 'スプラッシュ');
  });

  testWidgets('画面を開いたまま言語を切り替えると、入力と理由の文言も変わる', (tester) async {
    useLocale(tester, const Locale('ja', 'JP'));
    await pumpApp(
      tester,
      FakeAdapter((_) => apiError(401, 'AUTH-001', '認証に失敗しました。')),
    );
    final login = find.byType(FilledButton);
    await tap(tester, login);
    expect(find.text(ja.emailRequired), findsOneWidget);

    useLocale(tester, const Locale('ko', 'KR'));
    await tester.pumpAndSettle();
    expect(find.text(ko.emailRequired), findsOneWidget);
    expect(find.text(ko.passwordRequired), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'a@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password1');
    await tap(tester, login);
    expect(find.text(ko.loginFailed), findsOneWidget);

    useLocale(tester, const Locale('ja', 'JP'));
    await tester.pumpAndSettle();
    expect(find.text(ja.loginFailed), findsOneWidget);
    expect(find.text('a@example.com'), findsOneWidget);
  });

  testWidgets('ログイン切れの知らせも、切り替えた言語で出る', (tester) async {
    useLocale(tester, const Locale('ja', 'JP'));
    await pumpApp(
      tester,
      FakeAdapter((_) => apiError(401, 'AUTH-003', '無効なRefresh Tokenです。')),
      refreshToken: 'refresh0',
    );
    expect(find.text(ja.sessionExpired), findsOneWidget);

    useLocale(tester, const Locale('ko', 'KR'));
    await tester.pumpAndSettle();
    expect(find.text(ko.sessionExpired), findsOneWidget);
  });

  testWidgets('退会とペットの入力エラーも、切り替えた言語で出る', (tester) async {
    useLocale(tester, const Locale('ja', 'JP'));
    await pumpApp(tester, server(role: 'ROLE_USER'), refreshToken: 'refresh0');
    final router = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    ).read(routerProvider);
    for (final (path, submit, before, after) in [
      (
        '/settings/withdrawal',
        ja.withdrawalOk,
        ja.passwordRequired,
        ko.passwordRequired,
      ),
      ('/pets/new', ja.register, ja.nameRequired, ko.nameRequired),
    ]) {
      useLocale(tester, const Locale('ja', 'JP'));
      router.go(path);
      await tester.pumpAndSettle();
      await tap(tester, find.widgetWithText(FilledButton, submit));
      expect(find.text(before), findsOneWidget, reason: path);

      useLocale(tester, const Locale('ko', 'KR'));
      await tester.pumpAndSettle();
      expect(find.text(after), findsOneWidget, reason: path);
    }
  });

  testWidgets('端末の言語の一覧は、上から順に対応する言語を選ぶ', (tester) async {
    useLocale(tester, const Locale('en', 'US'), const Locale('ko', 'KR'));
    await pumpApp(tester, FakeAdapter((_) => ok()));
    expect(find.widgetWithText(FilledButton, ko.login), findsOneWidget);
  });

  testWidgets('韓国語以外の端末は日本語', (tester) async {
    useLocale(tester, const Locale('de', 'DE'));
    await pumpApp(tester, FakeAdapter((_) => ok()));

    expect(find.widgetWithText(FilledButton, 'ログイン'), findsOneWidget);
    final context = tester.element(find.byType(FilledButton));
    expect(Localizations.localeOf(context), const Locale('ja'));
  });

  test('Android と iOS は両方の言語を宣言する', () {
    final android = File('android/app/src/main/res/xml/locales_config.xml')
        .readAsStringSync();
    final ios = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:localeConfig="@xml/locales_config"'),
    );
    for (final locale in AppLocalizations.supportedLocales) {
      expect(android, contains('android:name="${locale.languageCode}"'));
      expect(ios, contains('<string>${locale.languageCode}</string>'));
    }
    expect(ios, contains('CFBundleLocalizations'));
  });
}
