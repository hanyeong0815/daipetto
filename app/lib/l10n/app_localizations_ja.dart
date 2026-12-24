// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get retry => '再試行';

  @override
  String get retrying => '再試行しています…';

  @override
  String get loading => '読み込み中';

  @override
  String get loadingText => '読み込み中…';

  @override
  String loadingSection(Object title) {
    return '$titleを読み込み中';
  }

  @override
  String get noData => 'データがありません。';

  @override
  String get cancel => 'キャンセル';

  @override
  String get close => '閉じる';

  @override
  String get sending => '送信中';

  @override
  String get sendingText => '送信中…';

  @override
  String get processing => '処理中';

  @override
  String get save => '保存';

  @override
  String get delete => '削除';

  @override
  String get deleteConfirmOk => '削除する';

  @override
  String get discardTitle => '入力内容を破棄しますか？';

  @override
  String get discardOk => '破棄する';

  @override
  String get listSeparator => '・';

  @override
  String get unset => '未設定';

  @override
  String get notRegistered => '未登録';

  @override
  String get backToHome => 'ホームへ戻る';

  @override
  String get prev => '前へ';

  @override
  String get next => '次へ';

  @override
  String get navHome => 'ホーム';

  @override
  String get navPets => 'ペット';

  @override
  String get notifications => '通知';

  @override
  String get accountMenu => 'アカウントメニュー';

  @override
  String get userManagement => 'ユーザー管理';

  @override
  String get settings => '設定';

  @override
  String get logout => 'ログアウト';

  @override
  String get logoutTitle => 'ログアウトしますか？';

  @override
  String get sessionExpired => 'ログインの有効期限が切れました。もう一度ログインしてください。';

  @override
  String get withdrawalDone => '退会が完了しました。ご利用ありがとうございました。';

  @override
  String get errorSessionChanged => 'ログイン状態が変わりました。';

  @override
  String get errorTimeout => '通信がタイムアウトしました。時間をおいて再度お試しください。';

  @override
  String get errorConnection => 'サーバーに接続できません。通信環境を確認してください。';

  @override
  String get errorUnreadable => 'サーバーの応答を読み取れませんでした。';

  @override
  String get errorUnknown => 'エラーが発生しました。時間をおいて再度お試しください。';

  @override
  String get serverAuth001 => '認証に失敗しました。';

  @override
  String get serverAuth002 => '利用停止中のアカウントです。';

  @override
  String get serverAuth003 => '無効なRefresh Tokenです。';

  @override
  String get serverAuth004 => '期限切れのRefresh Tokenです。';

  @override
  String get serverAuth005 => 'アクセス権限がありません。';

  @override
  String get serverAuth006 => 'サポートされていないTokenです。';

  @override
  String get serverAuth007 => '試行回数が多すぎます。1分ほど待ってから再度お試しください。';

  @override
  String get serverAuth999 => '認証関連エラーです。';

  @override
  String get serverUser001 => '既に登録済みのメールアドレスです。';

  @override
  String get checkInput => '入力内容を確認してください。';

  @override
  String get serverUser003 => '存在しないユーザーです。';

  @override
  String get serverUser005 => '自分自身のアカウントの状態・権限は変更できません。';

  @override
  String get serverUser006 => 'パスワードが正しくありません。';

  @override
  String get serverUser007 => 'システム管理者は退会できません。権限を変更してから退会してください。';

  @override
  String get serverUser999 => 'ユーザー関連エラーです。';

  @override
  String get serverPet001 => '存在しないペットです。';

  @override
  String get serverPet002 => '飼い主が異なります。';

  @override
  String get serverPet999 => 'ペット関連エラーです。';

  @override
  String get serverHealth001 => '存在しない健康記録です。';

  @override
  String get serverNotOwnedPet => '存在しないペット、または他のユーザーのペットです。';

  @override
  String get serverHealth999 => '健康記録関連エラーです。';

  @override
  String get serverNotification001 => '存在しない通知です。';

  @override
  String get serverNotification002 => '通知の受信者本人ではありません。';

  @override
  String get serverNotification999 => '通知関連エラーです。';

  @override
  String get serverVaccination001 => '存在しないワクチン接種予定です。';

  @override
  String get serverVaccination003 => '現在の状態では変更できません。';

  @override
  String get serverVaccination999 => 'ワクチン接種関連エラーです。';

  @override
  String get serverAnalysis002 => '期間の指定が不正です。';

  @override
  String get serverAnalysis003 => '分析サービスを利用できません。時間をおいて再度お試しください。';

  @override
  String get serverAnalysis999 => '分析関連エラーです。';

  @override
  String get serverCommon001 => '存在しないURLです。';

  @override
  String get serverCommon002 => '許可されていないHTTPメソッドです。';

  @override
  String get serverCommon003 => '対応していないContent-Typeです。';

  @override
  String get serverServer001 => 'サーバーでエラーが発生しました。時間をおいて再度お試しください。';

  @override
  String get emailRequired => 'メールアドレスを入力してください。';

  @override
  String get emailFormat => 'メールアドレス形式で入力してください。';

  @override
  String get emailTooLong => 'メールアドレスは255文字以内で入力してください。';

  @override
  String get passwordRequired => 'パスワードを入力してください。';

  @override
  String get passwordLength => 'パスワードは8文字以上100文字以内で入力してください。';

  @override
  String get passwordLettersDigits => 'パスワードは英字と数字の両方を含めてください。';

  @override
  String get passwordTooLong => 'パスワードは72バイト以内で入力してください。';

  @override
  String get passwordMismatch => 'パスワードが一致しません。';

  @override
  String get nicknameRequired => 'ニックネームを入力してください。';

  @override
  String get nicknameTooLong => 'ニックネームは50文字以内で入力してください。';

  @override
  String get tagline => '大事なペットをもっと大切に。';

  @override
  String get email => 'メールアドレス';

  @override
  String get password => 'パスワード';

  @override
  String get passwordConfirm => 'パスワード確認';

  @override
  String get passwordHelper => '英字と数字を含む8文字以上';

  @override
  String get showPassword => 'パスワードを表示';

  @override
  String get hidePassword => 'パスワードを隠す';

  @override
  String get nickname => 'ニックネーム';

  @override
  String get login => 'ログイン';

  @override
  String get loginFailed => 'メールアドレスまたはパスワードが正しくありません。';

  @override
  String get toRegister => 'アカウントをお持ちでない方は会員登録';

  @override
  String get agreeRequired => '必須項目を確認して、チェックを入れてください。';

  @override
  String get registered => '会員登録が完了しました。ログインしてください。';

  @override
  String get confirmAge => '16歳以上です（必須）';

  @override
  String get agreeTerms => '利用規約への同意（必須）';

  @override
  String get readTerms => '利用規約を読む';

  @override
  String get confirmPrivacy => 'プライバシーポリシーを確認しました（必須）';

  @override
  String get readPrivacy => 'プライバシーポリシーを読む';

  @override
  String get registerSubmit => '会員登録を完了する';

  @override
  String get backToLogin => 'ログインに戻る';

  @override
  String get terms => '利用規約';

  @override
  String get privacy => 'プライバシーポリシー';

  @override
  String get licenses => 'ライセンス';

  @override
  String get account => 'アカウント';

  @override
  String get withdrawal => '退会';

  @override
  String get withdrawalUnknown =>
      '通信できず、退会できたか確認できませんでした。時間をおいてアプリを開き直し、ログインできるか確認してください。';

  @override
  String get withdrawalConfirmTitle => '退会しますか？';

  @override
  String get withdrawalIrreversible => '退会は取り消せません。';

  @override
  String get withdrawalOk => '退会する';

  @override
  String get withdrawalErasedHeading => '消える情報';

  @override
  String get withdrawalErased =>
      '・メールアドレス、ニックネーム、パスワード\n・ペットの名前、品種、マイクロチップ番号\n・健康記録の症状とメモ\n・ワクチン名\n・通知';

  @override
  String get withdrawalKeptHeading => 'あなたと結び付かない形で残る情報';

  @override
  String get withdrawalKept =>
      '・ペットの種類、生年月日、性別、体重、不妊・去勢手術の有無\n・健康記録の日付と体重\n・ワクチン接種の日付と状態\n・アカウントの登録日、退会日、利用状態、権限';

  @override
  String get withdrawalAdmin =>
      'システム管理者は退会できません。先に、ほかの管理者に権限を一般ユーザーへ変更してもらってください。変更後は、もう一度ログインしてください。';

  @override
  String get roleUser => '一般ユーザー';

  @override
  String get roleAdmin => 'システム管理者';

  @override
  String get statusSuspended => '停止中';

  @override
  String get statusActive => '利用中';

  @override
  String adminTarget(Object nickname, Object email) {
    return '対象：$nickname（$email）';
  }

  @override
  String get filter => '絞り込み';

  @override
  String get filterRole => '権限';

  @override
  String get filterStatus => '状態';

  @override
  String get allRoles => 'すべての権限';

  @override
  String get allStatuses => 'すべての状態';

  @override
  String get adminSearch => 'メール・ニックネーム';

  @override
  String get clearRoleFilter => '権限の絞り込みを解除';

  @override
  String get clearStatusFilter => '状態の絞り込みを解除';

  @override
  String get noUsers => '該当するユーザーはいません。';

  @override
  String userCount(Object count) {
    return '該当 $count名';
  }

  @override
  String selfName(Object nickname) {
    return '$nickname（自分）';
  }

  @override
  String roleAndStatus(Object role, Object status) {
    return '$role・$status';
  }

  @override
  String registeredOn(Object date) {
    return '登録日 $date';
  }

  @override
  String userActions(Object nickname) {
    return '$nicknameの操作';
  }

  @override
  String get activateTitle => '停止を解除しますか？';

  @override
  String get suspendTitle => 'アカウントを停止しますか？';

  @override
  String get activateOk => '停止解除';

  @override
  String get suspendOk => '停止する';

  @override
  String get activated => '停止を解除しました。';

  @override
  String get suspended => 'アカウントを停止しました。';

  @override
  String get activateMenu => '停止を解除';

  @override
  String get suspendMenu => 'アカウントを停止';

  @override
  String changeRoleTitle(Object role) {
    return '権限を「$role」に変更しますか？';
  }

  @override
  String get changeRoleOk => '変更する';

  @override
  String get roleChanged => '権限を変更しました。';

  @override
  String changeRoleMenu(Object role) {
    return '$roleに変更';
  }

  @override
  String markAllFailed(Object count, Object error) {
    return '$count件を既読にできませんでした。$error';
  }

  @override
  String get noNotifications => '通知はありません。ワクチン接種の予定日が近づくと、ここに届きます。';

  @override
  String get unread => '未読';

  @override
  String get markAllRead => 'すべて既読にする';

  @override
  String get reminderTitle => 'ワクチン接種予定';

  @override
  String reminderMessage(Object pet, Object vaccine, Object date) {
    return '$petの$vaccine接種予定日（$date）が近づいています。';
  }

  @override
  String get analysis => '分析';

  @override
  String get analysisDisclaimer =>
      '記録をもとにした参考値です。医学的な診断ではありません。気になる症状は獣医師に相談してください。';

  @override
  String get weightTrend => '体重の推移';

  @override
  String get healthScore => '健康スコア';

  @override
  String get vaccinationSchedule => 'ワクチン接種予定';

  @override
  String get noWeightData => '体重の記録がまだありません。';

  @override
  String get addHealthRecord => '健康記録を追加する';

  @override
  String latestWeight(Object weight) {
    return '最新 $weight';
  }

  @override
  String weightChange(Object change) {
    return '最初の記録からの変化 $change';
  }

  @override
  String get rateUnavailable => '変化率は計算できません';

  @override
  String changeRate(Object rate) {
    return '変化率 $rate%';
  }

  @override
  String recordList(Object count) {
    return '記録の一覧（$count件）';
  }

  @override
  String dateAndWeight(Object date, Object weight) {
    return '$date　$weight';
  }

  @override
  String get gradeGood => '良好';

  @override
  String get gradeCaution => '注意';

  @override
  String get gradeWarning => '要確認';

  @override
  String get gradeNoData => 'データ不足';

  @override
  String scorePoints(Object score) {
    return '$score / 100点';
  }

  @override
  String gradeLine(Object grade) {
    return '評価：$grade';
  }

  @override
  String periodLine(Object from, Object to) {
    return '対象期間 $from 〜 $to';
  }

  @override
  String get noScore => '直近30日の健康記録がないため、スコアを計算できません。';

  @override
  String get factorWeight => '体重の変化';

  @override
  String factorWeightResult(Object value) {
    return '期間内の最初と最後の体重の差は $value% です。';
  }

  @override
  String get factorWeightSkipped => '期間内の体重の記録が2日分未満などのため、評価していません。';

  @override
  String get factorWeightRule => '5%以上の増減で15点、10%以上で30点を引きます。';

  @override
  String get factorSymptom => '症状の頻度';

  @override
  String factorSymptomResult(Object value) {
    return '症状を記録した日は $value日です。';
  }

  @override
  String get factorSymptomSkipped => '期間内の健康記録がないため、評価していません。';

  @override
  String get factorSymptomRule => '1日につき10点（最大40点）を引きます。';

  @override
  String get factorOther => 'その他の項目';

  @override
  String get factorSkipped => '評価していません。';

  @override
  String get noPenalty => '減点なし';

  @override
  String penalty(Object points) {
    return '減点 $points点';
  }

  @override
  String get noVaccinationHistory => 'ワクチン接種予定や接種の履歴がまだありません。';

  @override
  String get addVaccinationSchedule => 'ワクチン接種予定を登録する';

  @override
  String scheduledOn(Object date) {
    return '予定（登録済み） $date';
  }

  @override
  String recommendedOn(Object date) {
    return '推奨（前回の接種の1年後） $date';
  }

  @override
  String overdueLine(Object due) {
    return '期限超過：$due';
  }

  @override
  String lastCompleted(Object date) {
    return '前回の接種日 $date';
  }

  @override
  String chartLabel(
    Object count,
    Object firstDate,
    Object lastDate,
    Object first,
    Object latest,
    Object min,
    Object max,
  ) {
    return '体重の推移グラフ。$count件、$firstDateから$lastDateまで。最初は$first、最新は$latest、最小$min、最大$max。';
  }

  @override
  String daysOverdue(Object days) {
    return '$days日超過';
  }

  @override
  String get today => '今日';

  @override
  String daysLeft(Object days) {
    return 'あと$days日';
  }

  @override
  String get healthRecords => '健康記録';

  @override
  String get addRecord => '記録を追加';

  @override
  String get editRecord => '記録を編集';

  @override
  String get deleteRecordTitle => 'この記録を削除しますか？';

  @override
  String deleteRecordMessage(Object date) {
    return '$date の記録を削除します。元に戻せません。';
  }

  @override
  String get recordDeleted => '記録を削除しました。';

  @override
  String get noHealthRecords => '健康記録はまだありません。\n「記録を追加」から登録できます。';

  @override
  String editRecordOn(Object date) {
    return '$dateの記録を編集';
  }

  @override
  String deleteRecordOn(Object date) {
    return '$dateの記録を削除';
  }

  @override
  String weightColon(Object weight) {
    return '体重: $weight';
  }

  @override
  String symptomColon(Object symptom) {
    return '症状: $symptom';
  }

  @override
  String memoColon(Object memo) {
    return 'メモ: $memo';
  }

  @override
  String get weightKeep => '保存済みの体重は削除できません。値を入力してください。';

  @override
  String get weightRange => '体重は0〜999.99（小数は2桁まで）の数値で入力してください。';

  @override
  String get recordNeedsValue => '体重・症状・メモのいずれかを入力してください。';

  @override
  String get recordSaved => '記録を保存しました。';

  @override
  String get date => '日付';

  @override
  String get weightOptional => '体重（任意）';

  @override
  String get symptomOptional => '症状（任意）';

  @override
  String get memoOptional => 'メモ（任意）';

  @override
  String get symptomTooLong => '症状は255文字以内で入力してください。';

  @override
  String get memoTooLong => 'メモは1000文字以内で入力してください。';

  @override
  String get pickDate => '日付を選ぶ';

  @override
  String greeting(Object name) {
    return 'こんにちは、$nameさん！';
  }

  @override
  String get ownerFallback => '飼い主';

  @override
  String get appIntro => 'Daipettoは、ペットの健康記録とワクチン接種の予定をまとめて管理するアプリです。';

  @override
  String get registerPet => 'ペットを登録する';

  @override
  String get healthSummaryHeading => '健康の記録';

  @override
  String get myPets => 'マイペット';

  @override
  String get vaccinationsPartialFailure => '一部のワクチン接種予定を読み込めませんでした。';

  @override
  String petVaccine(Object pet, Object vaccine) {
    return '$pet：$vaccine';
  }

  @override
  String plannedDate(Object date) {
    return '予定日 $date';
  }

  @override
  String get loadingVaccinations => 'ワクチン接種予定を読み込み中';

  @override
  String get noVaccinations => 'ワクチン接種予定はありません。';

  @override
  String showMorePets(Object count) {
    return '残り$count匹の記録を表示';
  }

  @override
  String healthLoadFailed(Object error) {
    return '健康記録を読み込めませんでした。$error';
  }

  @override
  String get loadingHealth => '健康記録を読み込み中';

  @override
  String get noHealthSummary => '健康記録はまだありません。';

  @override
  String get noChange => '前回から変化なし';

  @override
  String weightDiff(Object diff) {
    return '前回より $diff';
  }

  @override
  String get noWeightRecord => '体重の記録はまだありません。';

  @override
  String weightOn(Object weight, Object date) {
    return '体重 $weight（$date）';
  }

  @override
  String symptomOn(Object symptom, Object date) {
    return '症状 $symptom（$date）';
  }

  @override
  String unreadLoadFailed(Object error) {
    return '通知を読み込めませんでした。$error（タップで再試行）';
  }

  @override
  String get checkingNotifications => '通知を確認中…';

  @override
  String unreadCount(Object count) {
    return '未読の通知 $count件';
  }

  @override
  String get typeDog => '犬';

  @override
  String get typeCat => '猫';

  @override
  String get typeRabbit => 'うさぎ';

  @override
  String get typeHamster => 'ハムスター';

  @override
  String get typeBird => '鳥';

  @override
  String get typeOther => 'その他';

  @override
  String get male => 'オス';

  @override
  String get female => 'メス';

  @override
  String get petDetail => 'ペット詳細';

  @override
  String get editPet => 'ペット情報を編集';

  @override
  String deletePetTitle(Object name) {
    return '$nameを削除しますか？';
  }

  @override
  String get deletePetMessage => 'このペットの記録と接種の予定も削除し、通知を消します。元に戻せません。';

  @override
  String get petDeleted => 'ペットを削除しました。';

  @override
  String get name => '名前';

  @override
  String get petType => '種類';

  @override
  String get breed => '品種';

  @override
  String get birthDate => '生年月日';

  @override
  String get age => '年齢';

  @override
  String get gender => '性別';

  @override
  String get weight => '体重';

  @override
  String get neutering => '不妊手術';

  @override
  String get done => '済み';

  @override
  String get notDone => '未実施';

  @override
  String get microchip => 'マイクロチップ番号';

  @override
  String get deleting => '削除中…';

  @override
  String get deletePet => 'このペットを削除';

  @override
  String get vaccinationsFetchFailed => 'ワクチン接種予定を取得できませんでした。';

  @override
  String get noUpcoming => '予定はありません。';

  @override
  String upcomingLine(Object vaccine, Object date, Object due) {
    return '$vaccine: $date（$due）';
  }

  @override
  String get unsupportedValue => '登録済みの値はこのアプリで未対応です。選び直さなければそのまま保存します。';

  @override
  String get petRegistered => 'ペットを登録しました。';

  @override
  String get saved => '保存しました。';

  @override
  String get petNewTitle => 'ペット登録';

  @override
  String get petEditTitle => 'ペット編集';

  @override
  String get nameRequiredLabel => '名前（必須）';

  @override
  String get nameRequired => '名前を入力してください。';

  @override
  String get nameTooLong => '名前は50文字以内で入力してください。';

  @override
  String get breedTooLong => '品種は100文字以内で入力してください。';

  @override
  String get clearBirthDate => '生年月日をクリア';

  @override
  String get petWeightInvalid => '体重は整数3桁・小数2桁までの0以上の数値で入力してください。';

  @override
  String get neutered => '不妊手術済み';

  @override
  String get microchipTooLong => 'マイクロチップ番号は15文字以内で入力してください。';

  @override
  String get register => '登録する';

  @override
  String get saveAction => '保存する';

  @override
  String ageMonths(Object months) {
    return '$monthsか月';
  }

  @override
  String ageYears(Object years) {
    return '$years歳';
  }

  @override
  String ageYearsMonths(Object years, Object months) {
    return '$years歳$monthsか月';
  }

  @override
  String get noPets => 'ペットが登録されていません。';

  @override
  String get breedUnregistered => '品種未登録';

  @override
  String get statusScheduled => '予定';

  @override
  String get statusCompleted => '完了';

  @override
  String get statusCancelled => '中止';

  @override
  String get completedPickerHelp => '接種日を選択';

  @override
  String get completeVaccination => '接種完了';

  @override
  String get completedDone => '接種完了を登録しました。';

  @override
  String get reschedulePickerHelp => '新しい接種予定日を選択';

  @override
  String get reschedule => '再登録';

  @override
  String get rescheduled => '予定を再登録しました。';

  @override
  String get cancelScheduleTitle => '予定を中止しますか？';

  @override
  String cancelScheduleMessage(Object name) {
    return '「$name」の予定を中止します。';
  }

  @override
  String get cancelScheduleOk => '中止する';

  @override
  String get scheduleCancelled => '予定を中止しました。';

  @override
  String get deleteScheduleTitle => '予定を削除しますか？';

  @override
  String deleteScheduleMessage(Object name) {
    return '「$name」とその通知を削除します。元に戻せません。';
  }

  @override
  String get scheduleDeleted => '予定を削除しました。';

  @override
  String get addSchedule => '予定を追加';

  @override
  String get noSchedules => 'ワクチン接種予定はまだありません。\n「予定を追加」から登録できます。';

  @override
  String get reminderInfo => '接種予定日が7日以内になると、朝9時に一度だけ通知でお知らせします。';

  @override
  String completedOn(Object date) {
    return '接種日 $date';
  }

  @override
  String completeSemantics(Object name) {
    return '$nameの接種完了';
  }

  @override
  String get cancelAction => '中止';

  @override
  String cancelSemantics(Object name) {
    return '$nameを中止';
  }

  @override
  String rescheduleSemantics(Object name) {
    return '$nameを再登録';
  }

  @override
  String deleteSemantics(Object name) {
    return '$nameを削除';
  }

  @override
  String get addScheduleTitle => 'ワクチン接種予定を追加';

  @override
  String get registerAction => '登録';

  @override
  String get scheduleRegistered => '予定を登録しました。';

  @override
  String get vaccineName => 'ワクチン名';

  @override
  String get vaccineNameHint => '例: 混合ワクチン、狂犬病';

  @override
  String get vaccineNameRequired => 'ワクチン名を入力してください。';

  @override
  String get vaccineNameTooLong => 'ワクチン名は100文字以内で入力してください。';

  @override
  String get scheduleDate => '接種予定日';
}
