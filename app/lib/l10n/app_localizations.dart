import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ja'),
    Locale('ko'),
  ];

  /// No description provided for @retry.
  ///
  /// In ja, this message translates to:
  /// **'再試行'**
  String get retry;

  /// No description provided for @retrying.
  ///
  /// In ja, this message translates to:
  /// **'再試行しています…'**
  String get retrying;

  /// No description provided for @loading.
  ///
  /// In ja, this message translates to:
  /// **'読み込み中'**
  String get loading;

  /// No description provided for @loadingText.
  ///
  /// In ja, this message translates to:
  /// **'読み込み中…'**
  String get loadingText;

  /// No description provided for @loadingSection.
  ///
  /// In ja, this message translates to:
  /// **'{title}を読み込み中'**
  String loadingSection(Object title);

  /// No description provided for @noData.
  ///
  /// In ja, this message translates to:
  /// **'データがありません。'**
  String get noData;

  /// No description provided for @cancel.
  ///
  /// In ja, this message translates to:
  /// **'キャンセル'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In ja, this message translates to:
  /// **'閉じる'**
  String get close;

  /// No description provided for @sending.
  ///
  /// In ja, this message translates to:
  /// **'送信中'**
  String get sending;

  /// No description provided for @sendingText.
  ///
  /// In ja, this message translates to:
  /// **'送信中…'**
  String get sendingText;

  /// No description provided for @processing.
  ///
  /// In ja, this message translates to:
  /// **'処理中'**
  String get processing;

  /// No description provided for @save.
  ///
  /// In ja, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In ja, this message translates to:
  /// **'削除'**
  String get delete;

  /// No description provided for @deleteConfirmOk.
  ///
  /// In ja, this message translates to:
  /// **'削除する'**
  String get deleteConfirmOk;

  /// No description provided for @discardTitle.
  ///
  /// In ja, this message translates to:
  /// **'入力内容を破棄しますか？'**
  String get discardTitle;

  /// No description provided for @discardOk.
  ///
  /// In ja, this message translates to:
  /// **'破棄する'**
  String get discardOk;

  /// No description provided for @listSeparator.
  ///
  /// In ja, this message translates to:
  /// **'・'**
  String get listSeparator;

  /// No description provided for @unset.
  ///
  /// In ja, this message translates to:
  /// **'未設定'**
  String get unset;

  /// No description provided for @notRegistered.
  ///
  /// In ja, this message translates to:
  /// **'未登録'**
  String get notRegistered;

  /// No description provided for @backToHome.
  ///
  /// In ja, this message translates to:
  /// **'ホームへ戻る'**
  String get backToHome;

  /// No description provided for @prev.
  ///
  /// In ja, this message translates to:
  /// **'前へ'**
  String get prev;

  /// No description provided for @next.
  ///
  /// In ja, this message translates to:
  /// **'次へ'**
  String get next;

  /// No description provided for @navHome.
  ///
  /// In ja, this message translates to:
  /// **'ホーム'**
  String get navHome;

  /// No description provided for @navPets.
  ///
  /// In ja, this message translates to:
  /// **'ペット'**
  String get navPets;

  /// No description provided for @notifications.
  ///
  /// In ja, this message translates to:
  /// **'通知'**
  String get notifications;

  /// No description provided for @accountMenu.
  ///
  /// In ja, this message translates to:
  /// **'アカウントメニュー'**
  String get accountMenu;

  /// No description provided for @userManagement.
  ///
  /// In ja, this message translates to:
  /// **'ユーザー管理'**
  String get userManagement;

  /// No description provided for @settings.
  ///
  /// In ja, this message translates to:
  /// **'設定'**
  String get settings;

  /// No description provided for @logout.
  ///
  /// In ja, this message translates to:
  /// **'ログアウト'**
  String get logout;

  /// No description provided for @logoutTitle.
  ///
  /// In ja, this message translates to:
  /// **'ログアウトしますか？'**
  String get logoutTitle;

  /// No description provided for @sessionExpired.
  ///
  /// In ja, this message translates to:
  /// **'ログインの有効期限が切れました。もう一度ログインしてください。'**
  String get sessionExpired;

  /// No description provided for @withdrawalDone.
  ///
  /// In ja, this message translates to:
  /// **'退会が完了しました。ご利用ありがとうございました。'**
  String get withdrawalDone;

  /// No description provided for @errorSessionChanged.
  ///
  /// In ja, this message translates to:
  /// **'ログイン状態が変わりました。'**
  String get errorSessionChanged;

  /// No description provided for @errorTimeout.
  ///
  /// In ja, this message translates to:
  /// **'通信がタイムアウトしました。時間をおいて再度お試しください。'**
  String get errorTimeout;

  /// No description provided for @errorConnection.
  ///
  /// In ja, this message translates to:
  /// **'サーバーに接続できません。通信環境を確認してください。'**
  String get errorConnection;

  /// No description provided for @errorUnreadable.
  ///
  /// In ja, this message translates to:
  /// **'サーバーの応答を読み取れませんでした。'**
  String get errorUnreadable;

  /// No description provided for @errorUnknown.
  ///
  /// In ja, this message translates to:
  /// **'エラーが発生しました。時間をおいて再度お試しください。'**
  String get errorUnknown;

  /// No description provided for @serverAuth001.
  ///
  /// In ja, this message translates to:
  /// **'認証に失敗しました。'**
  String get serverAuth001;

  /// No description provided for @serverAuth002.
  ///
  /// In ja, this message translates to:
  /// **'利用停止中のアカウントです。'**
  String get serverAuth002;

  /// No description provided for @serverAuth003.
  ///
  /// In ja, this message translates to:
  /// **'無効なRefresh Tokenです。'**
  String get serverAuth003;

  /// No description provided for @serverAuth004.
  ///
  /// In ja, this message translates to:
  /// **'期限切れのRefresh Tokenです。'**
  String get serverAuth004;

  /// No description provided for @serverAuth005.
  ///
  /// In ja, this message translates to:
  /// **'アクセス権限がありません。'**
  String get serverAuth005;

  /// No description provided for @serverAuth006.
  ///
  /// In ja, this message translates to:
  /// **'サポートされていないTokenです。'**
  String get serverAuth006;

  /// No description provided for @serverAuth007.
  ///
  /// In ja, this message translates to:
  /// **'試行回数が多すぎます。1分ほど待ってから再度お試しください。'**
  String get serverAuth007;

  /// No description provided for @serverAuth999.
  ///
  /// In ja, this message translates to:
  /// **'認証関連エラーです。'**
  String get serverAuth999;

  /// No description provided for @serverUser001.
  ///
  /// In ja, this message translates to:
  /// **'既に登録済みのメールアドレスです。'**
  String get serverUser001;

  /// No description provided for @checkInput.
  ///
  /// In ja, this message translates to:
  /// **'入力内容を確認してください。'**
  String get checkInput;

  /// No description provided for @serverUser003.
  ///
  /// In ja, this message translates to:
  /// **'存在しないユーザーです。'**
  String get serverUser003;

  /// No description provided for @serverUser005.
  ///
  /// In ja, this message translates to:
  /// **'自分自身のアカウントの状態・権限は変更できません。'**
  String get serverUser005;

  /// No description provided for @serverUser006.
  ///
  /// In ja, this message translates to:
  /// **'パスワードが正しくありません。'**
  String get serverUser006;

  /// No description provided for @serverUser007.
  ///
  /// In ja, this message translates to:
  /// **'システム管理者は退会できません。権限を変更してから退会してください。'**
  String get serverUser007;

  /// No description provided for @serverUser999.
  ///
  /// In ja, this message translates to:
  /// **'ユーザー関連エラーです。'**
  String get serverUser999;

  /// No description provided for @serverPet001.
  ///
  /// In ja, this message translates to:
  /// **'存在しないペットです。'**
  String get serverPet001;

  /// No description provided for @serverPet002.
  ///
  /// In ja, this message translates to:
  /// **'飼い主が異なります。'**
  String get serverPet002;

  /// No description provided for @serverPet999.
  ///
  /// In ja, this message translates to:
  /// **'ペット関連エラーです。'**
  String get serverPet999;

  /// No description provided for @serverHealth001.
  ///
  /// In ja, this message translates to:
  /// **'存在しない健康記録です。'**
  String get serverHealth001;

  /// No description provided for @serverNotOwnedPet.
  ///
  /// In ja, this message translates to:
  /// **'存在しないペット、または他のユーザーのペットです。'**
  String get serverNotOwnedPet;

  /// No description provided for @serverHealth999.
  ///
  /// In ja, this message translates to:
  /// **'健康記録関連エラーです。'**
  String get serverHealth999;

  /// No description provided for @serverNotification001.
  ///
  /// In ja, this message translates to:
  /// **'存在しない通知です。'**
  String get serverNotification001;

  /// No description provided for @serverNotification002.
  ///
  /// In ja, this message translates to:
  /// **'通知の受信者本人ではありません。'**
  String get serverNotification002;

  /// No description provided for @serverNotification999.
  ///
  /// In ja, this message translates to:
  /// **'通知関連エラーです。'**
  String get serverNotification999;

  /// No description provided for @serverVaccination001.
  ///
  /// In ja, this message translates to:
  /// **'存在しないワクチン接種予定です。'**
  String get serverVaccination001;

  /// No description provided for @serverVaccination003.
  ///
  /// In ja, this message translates to:
  /// **'現在の状態では変更できません。'**
  String get serverVaccination003;

  /// No description provided for @serverVaccination999.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種関連エラーです。'**
  String get serverVaccination999;

  /// No description provided for @serverAnalysis002.
  ///
  /// In ja, this message translates to:
  /// **'期間の指定が不正です。'**
  String get serverAnalysis002;

  /// No description provided for @serverAnalysis003.
  ///
  /// In ja, this message translates to:
  /// **'分析サービスを利用できません。時間をおいて再度お試しください。'**
  String get serverAnalysis003;

  /// No description provided for @serverAnalysis999.
  ///
  /// In ja, this message translates to:
  /// **'分析関連エラーです。'**
  String get serverAnalysis999;

  /// No description provided for @serverCommon001.
  ///
  /// In ja, this message translates to:
  /// **'存在しないURLです。'**
  String get serverCommon001;

  /// No description provided for @serverCommon002.
  ///
  /// In ja, this message translates to:
  /// **'許可されていないHTTPメソッドです。'**
  String get serverCommon002;

  /// No description provided for @serverCommon003.
  ///
  /// In ja, this message translates to:
  /// **'対応していないContent-Typeです。'**
  String get serverCommon003;

  /// No description provided for @serverServer001.
  ///
  /// In ja, this message translates to:
  /// **'サーバーでエラーが発生しました。時間をおいて再度お試しください。'**
  String get serverServer001;

  /// No description provided for @emailRequired.
  ///
  /// In ja, this message translates to:
  /// **'メールアドレスを入力してください。'**
  String get emailRequired;

  /// No description provided for @emailFormat.
  ///
  /// In ja, this message translates to:
  /// **'メールアドレス形式で入力してください。'**
  String get emailFormat;

  /// No description provided for @emailTooLong.
  ///
  /// In ja, this message translates to:
  /// **'メールアドレスは255文字以内で入力してください。'**
  String get emailTooLong;

  /// No description provided for @passwordRequired.
  ///
  /// In ja, this message translates to:
  /// **'パスワードを入力してください。'**
  String get passwordRequired;

  /// No description provided for @passwordLength.
  ///
  /// In ja, this message translates to:
  /// **'パスワードは8文字以上100文字以内で入力してください。'**
  String get passwordLength;

  /// No description provided for @passwordLettersDigits.
  ///
  /// In ja, this message translates to:
  /// **'パスワードは英字と数字の両方を含めてください。'**
  String get passwordLettersDigits;

  /// No description provided for @passwordTooLong.
  ///
  /// In ja, this message translates to:
  /// **'パスワードは72バイト以内で入力してください。'**
  String get passwordTooLong;

  /// No description provided for @passwordMismatch.
  ///
  /// In ja, this message translates to:
  /// **'パスワードが一致しません。'**
  String get passwordMismatch;

  /// No description provided for @nicknameRequired.
  ///
  /// In ja, this message translates to:
  /// **'ニックネームを入力してください。'**
  String get nicknameRequired;

  /// No description provided for @nicknameTooLong.
  ///
  /// In ja, this message translates to:
  /// **'ニックネームは50文字以内で入力してください。'**
  String get nicknameTooLong;

  /// No description provided for @tagline.
  ///
  /// In ja, this message translates to:
  /// **'大事なペットをもっと大切に。'**
  String get tagline;

  /// No description provided for @email.
  ///
  /// In ja, this message translates to:
  /// **'メールアドレス'**
  String get email;

  /// No description provided for @password.
  ///
  /// In ja, this message translates to:
  /// **'パスワード'**
  String get password;

  /// No description provided for @passwordConfirm.
  ///
  /// In ja, this message translates to:
  /// **'パスワード確認'**
  String get passwordConfirm;

  /// No description provided for @passwordHelper.
  ///
  /// In ja, this message translates to:
  /// **'英字と数字を含む8文字以上'**
  String get passwordHelper;

  /// No description provided for @showPassword.
  ///
  /// In ja, this message translates to:
  /// **'パスワードを表示'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In ja, this message translates to:
  /// **'パスワードを隠す'**
  String get hidePassword;

  /// No description provided for @nickname.
  ///
  /// In ja, this message translates to:
  /// **'ニックネーム'**
  String get nickname;

  /// No description provided for @login.
  ///
  /// In ja, this message translates to:
  /// **'ログイン'**
  String get login;

  /// No description provided for @loginFailed.
  ///
  /// In ja, this message translates to:
  /// **'メールアドレスまたはパスワードが正しくありません。'**
  String get loginFailed;

  /// No description provided for @toRegister.
  ///
  /// In ja, this message translates to:
  /// **'アカウントをお持ちでない方は会員登録'**
  String get toRegister;

  /// No description provided for @agreeRequired.
  ///
  /// In ja, this message translates to:
  /// **'必須項目を確認して、チェックを入れてください。'**
  String get agreeRequired;

  /// No description provided for @registered.
  ///
  /// In ja, this message translates to:
  /// **'会員登録が完了しました。ログインしてください。'**
  String get registered;

  /// No description provided for @confirmAge.
  ///
  /// In ja, this message translates to:
  /// **'16歳以上です（必須）'**
  String get confirmAge;

  /// No description provided for @agreeTerms.
  ///
  /// In ja, this message translates to:
  /// **'利用規約への同意（必須）'**
  String get agreeTerms;

  /// No description provided for @readTerms.
  ///
  /// In ja, this message translates to:
  /// **'利用規約を読む'**
  String get readTerms;

  /// No description provided for @confirmPrivacy.
  ///
  /// In ja, this message translates to:
  /// **'プライバシーポリシーを確認しました（⁠必⁠須⁠）'**
  String get confirmPrivacy;

  /// No description provided for @readPrivacy.
  ///
  /// In ja, this message translates to:
  /// **'プライバシーポリシーを読む'**
  String get readPrivacy;

  /// No description provided for @registerSubmit.
  ///
  /// In ja, this message translates to:
  /// **'会員登録を完了する'**
  String get registerSubmit;

  /// No description provided for @backToLogin.
  ///
  /// In ja, this message translates to:
  /// **'ログインに戻る'**
  String get backToLogin;

  /// No description provided for @terms.
  ///
  /// In ja, this message translates to:
  /// **'利用規約'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In ja, this message translates to:
  /// **'プライバシーポリシー'**
  String get privacy;

  /// No description provided for @licenses.
  ///
  /// In ja, this message translates to:
  /// **'ライセンス'**
  String get licenses;

  /// No description provided for @account.
  ///
  /// In ja, this message translates to:
  /// **'アカウント'**
  String get account;

  /// No description provided for @withdrawal.
  ///
  /// In ja, this message translates to:
  /// **'退会'**
  String get withdrawal;

  /// No description provided for @withdrawalUnknown.
  ///
  /// In ja, this message translates to:
  /// **'通信できず、退会できたか確認できませんでした。時間をおいてアプリを開き直し、ログインできるか確認してください。'**
  String get withdrawalUnknown;

  /// No description provided for @withdrawalConfirmTitle.
  ///
  /// In ja, this message translates to:
  /// **'退会しますか？'**
  String get withdrawalConfirmTitle;

  /// No description provided for @withdrawalIrreversible.
  ///
  /// In ja, this message translates to:
  /// **'退会は取り消せません。'**
  String get withdrawalIrreversible;

  /// No description provided for @withdrawalOk.
  ///
  /// In ja, this message translates to:
  /// **'退会する'**
  String get withdrawalOk;

  /// No description provided for @withdrawalErasedHeading.
  ///
  /// In ja, this message translates to:
  /// **'消える情報'**
  String get withdrawalErasedHeading;

  /// No description provided for @withdrawalErased.
  ///
  /// In ja, this message translates to:
  /// **'・メールアドレス、ニックネーム、パスワード\n・ペットの名前、品種、マイクロチップ番号\n・健康記録の症状とメモ\n・ワクチン名\n・通知'**
  String get withdrawalErased;

  /// No description provided for @withdrawalKeptHeading.
  ///
  /// In ja, this message translates to:
  /// **'あなたと結び付かない形で残る情報'**
  String get withdrawalKeptHeading;

  /// No description provided for @withdrawalKept.
  ///
  /// In ja, this message translates to:
  /// **'・ペットの種類、生年月日、性別、体重、不妊・去勢手術の有無\n・健康記録の日付と体重\n・ワクチン接種の日付と状態\n・アカウントの登録日、退会日、利用状態、権限'**
  String get withdrawalKept;

  /// No description provided for @withdrawalAdmin.
  ///
  /// In ja, this message translates to:
  /// **'システム管理者は退会できません。先に、ほかの管理者に権限を一般ユーザーへ変更してもらってください。変更後は、もう一度ログインしてください。'**
  String get withdrawalAdmin;

  /// No description provided for @roleUser.
  ///
  /// In ja, this message translates to:
  /// **'一般ユーザー'**
  String get roleUser;

  /// No description provided for @roleAdmin.
  ///
  /// In ja, this message translates to:
  /// **'システム管理者'**
  String get roleAdmin;

  /// No description provided for @statusSuspended.
  ///
  /// In ja, this message translates to:
  /// **'停止中'**
  String get statusSuspended;

  /// No description provided for @statusActive.
  ///
  /// In ja, this message translates to:
  /// **'利用中'**
  String get statusActive;

  /// No description provided for @adminTarget.
  ///
  /// In ja, this message translates to:
  /// **'対象：{nickname}（{email}）'**
  String adminTarget(Object nickname, Object email);

  /// No description provided for @filter.
  ///
  /// In ja, this message translates to:
  /// **'絞り込み'**
  String get filter;

  /// No description provided for @filterRole.
  ///
  /// In ja, this message translates to:
  /// **'権限'**
  String get filterRole;

  /// No description provided for @filterStatus.
  ///
  /// In ja, this message translates to:
  /// **'状態'**
  String get filterStatus;

  /// No description provided for @allRoles.
  ///
  /// In ja, this message translates to:
  /// **'すべての権限'**
  String get allRoles;

  /// No description provided for @allStatuses.
  ///
  /// In ja, this message translates to:
  /// **'すべての状態'**
  String get allStatuses;

  /// No description provided for @adminSearch.
  ///
  /// In ja, this message translates to:
  /// **'メール・ニックネーム'**
  String get adminSearch;

  /// No description provided for @clearRoleFilter.
  ///
  /// In ja, this message translates to:
  /// **'権限の絞り込みを解除'**
  String get clearRoleFilter;

  /// No description provided for @clearStatusFilter.
  ///
  /// In ja, this message translates to:
  /// **'状態の絞り込みを解除'**
  String get clearStatusFilter;

  /// No description provided for @noUsers.
  ///
  /// In ja, this message translates to:
  /// **'該当するユーザーはいません。'**
  String get noUsers;

  /// No description provided for @userCount.
  ///
  /// In ja, this message translates to:
  /// **'該当 {count}名'**
  String userCount(Object count);

  /// No description provided for @selfName.
  ///
  /// In ja, this message translates to:
  /// **'{nickname}（自分）'**
  String selfName(Object nickname);

  /// No description provided for @roleAndStatus.
  ///
  /// In ja, this message translates to:
  /// **'{role}・{status}'**
  String roleAndStatus(Object role, Object status);

  /// No description provided for @registeredOn.
  ///
  /// In ja, this message translates to:
  /// **'登録日 {date}'**
  String registeredOn(Object date);

  /// No description provided for @userActions.
  ///
  /// In ja, this message translates to:
  /// **'{nickname}の操作'**
  String userActions(Object nickname);

  /// No description provided for @activateTitle.
  ///
  /// In ja, this message translates to:
  /// **'停止を解除しますか？'**
  String get activateTitle;

  /// No description provided for @suspendTitle.
  ///
  /// In ja, this message translates to:
  /// **'アカウントを停止しますか？'**
  String get suspendTitle;

  /// No description provided for @activateOk.
  ///
  /// In ja, this message translates to:
  /// **'停止解除'**
  String get activateOk;

  /// No description provided for @suspendOk.
  ///
  /// In ja, this message translates to:
  /// **'停止する'**
  String get suspendOk;

  /// No description provided for @activated.
  ///
  /// In ja, this message translates to:
  /// **'停止を解除しました。'**
  String get activated;

  /// No description provided for @suspended.
  ///
  /// In ja, this message translates to:
  /// **'アカウントを停止しました。'**
  String get suspended;

  /// No description provided for @activateMenu.
  ///
  /// In ja, this message translates to:
  /// **'停止を解除'**
  String get activateMenu;

  /// No description provided for @suspendMenu.
  ///
  /// In ja, this message translates to:
  /// **'アカウントを停止'**
  String get suspendMenu;

  /// No description provided for @changeRoleTitle.
  ///
  /// In ja, this message translates to:
  /// **'権限を「{role}」に変更しますか？'**
  String changeRoleTitle(Object role);

  /// No description provided for @changeRoleOk.
  ///
  /// In ja, this message translates to:
  /// **'変更する'**
  String get changeRoleOk;

  /// No description provided for @roleChanged.
  ///
  /// In ja, this message translates to:
  /// **'権限を変更しました。'**
  String get roleChanged;

  /// No description provided for @changeRoleMenu.
  ///
  /// In ja, this message translates to:
  /// **'{role}に変更'**
  String changeRoleMenu(Object role);

  /// No description provided for @markAllFailed.
  ///
  /// In ja, this message translates to:
  /// **'{count}件を既読にできませんでした。{error}'**
  String markAllFailed(Object count, Object error);

  /// No description provided for @noNotifications.
  ///
  /// In ja, this message translates to:
  /// **'通知はありません。ワクチン接種の予定日が近づくと、ここに届きます。'**
  String get noNotifications;

  /// No description provided for @unread.
  ///
  /// In ja, this message translates to:
  /// **'未読'**
  String get unread;

  /// No description provided for @markAllRead.
  ///
  /// In ja, this message translates to:
  /// **'すべて既読にする'**
  String get markAllRead;

  /// No description provided for @reminderTitle.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定'**
  String get reminderTitle;

  /// No description provided for @reminderMessage.
  ///
  /// In ja, this message translates to:
  /// **'{pet}の{vaccine}接種予定日（{date}）が近づいています。'**
  String reminderMessage(Object pet, Object vaccine, Object date);

  /// No description provided for @analysis.
  ///
  /// In ja, this message translates to:
  /// **'分析'**
  String get analysis;

  /// No description provided for @analysisDisclaimer.
  ///
  /// In ja, this message translates to:
  /// **'記録をもとにした参考値です。医学的な診断ではありません。気になる症状は獣医師に相談してください。'**
  String get analysisDisclaimer;

  /// No description provided for @weightTrend.
  ///
  /// In ja, this message translates to:
  /// **'体重の推移'**
  String get weightTrend;

  /// No description provided for @healthScore.
  ///
  /// In ja, this message translates to:
  /// **'健康スコア'**
  String get healthScore;

  /// No description provided for @vaccinationSchedule.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定'**
  String get vaccinationSchedule;

  /// No description provided for @noWeightData.
  ///
  /// In ja, this message translates to:
  /// **'体重の記録がまだありません。'**
  String get noWeightData;

  /// No description provided for @addHealthRecord.
  ///
  /// In ja, this message translates to:
  /// **'健康記録を追加する'**
  String get addHealthRecord;

  /// No description provided for @latestLabel.
  ///
  /// In ja, this message translates to:
  /// **'最新'**
  String get latestLabel;

  /// No description provided for @weightChange.
  ///
  /// In ja, this message translates to:
  /// **'最初の記録からの変化 {change}'**
  String weightChange(Object change);

  /// No description provided for @rateUnavailable.
  ///
  /// In ja, this message translates to:
  /// **'変化率は計算できません'**
  String get rateUnavailable;

  /// No description provided for @changeRate.
  ///
  /// In ja, this message translates to:
  /// **'変化率 {rate}%'**
  String changeRate(Object rate);

  /// No description provided for @recordList.
  ///
  /// In ja, this message translates to:
  /// **'記録の一覧（{count}件）'**
  String recordList(Object count);

  /// No description provided for @dateAndWeight.
  ///
  /// In ja, this message translates to:
  /// **'{date}　{weight}'**
  String dateAndWeight(Object date, Object weight);

  /// No description provided for @gradeGood.
  ///
  /// In ja, this message translates to:
  /// **'良好'**
  String get gradeGood;

  /// No description provided for @gradeCaution.
  ///
  /// In ja, this message translates to:
  /// **'注意'**
  String get gradeCaution;

  /// No description provided for @gradeWarning.
  ///
  /// In ja, this message translates to:
  /// **'要確認'**
  String get gradeWarning;

  /// No description provided for @gradeNoData.
  ///
  /// In ja, this message translates to:
  /// **'データ不足'**
  String get gradeNoData;

  /// No description provided for @scorePoints.
  ///
  /// In ja, this message translates to:
  /// **'{score} / 100点'**
  String scorePoints(Object score);

  /// No description provided for @gradeLine.
  ///
  /// In ja, this message translates to:
  /// **'評価：{grade}'**
  String gradeLine(Object grade);

  /// No description provided for @periodLine.
  ///
  /// In ja, this message translates to:
  /// **'対象期間 {from} 〜 {to}'**
  String periodLine(Object from, Object to);

  /// No description provided for @noScore.
  ///
  /// In ja, this message translates to:
  /// **'直近30日の健康記録がないため、スコアを計算できません。'**
  String get noScore;

  /// No description provided for @factorWeight.
  ///
  /// In ja, this message translates to:
  /// **'体重の変化'**
  String get factorWeight;

  /// No description provided for @factorWeightResult.
  ///
  /// In ja, this message translates to:
  /// **'期間内の最初と最後の体重の差は {value}% です。'**
  String factorWeightResult(Object value);

  /// No description provided for @factorWeightSkipped.
  ///
  /// In ja, this message translates to:
  /// **'期間内の体重の記録が2日分未満などのため、評価していません。'**
  String get factorWeightSkipped;

  /// No description provided for @factorWeightRule.
  ///
  /// In ja, this message translates to:
  /// **'5%以上の増減で15点、10%以上で30点を引きます。'**
  String get factorWeightRule;

  /// No description provided for @factorSymptom.
  ///
  /// In ja, this message translates to:
  /// **'症状の頻度'**
  String get factorSymptom;

  /// No description provided for @factorSymptomResult.
  ///
  /// In ja, this message translates to:
  /// **'症状を記録した日は {value}日です。'**
  String factorSymptomResult(Object value);

  /// No description provided for @factorSymptomSkipped.
  ///
  /// In ja, this message translates to:
  /// **'期間内の健康記録がないため、評価していません。'**
  String get factorSymptomSkipped;

  /// No description provided for @factorSymptomRule.
  ///
  /// In ja, this message translates to:
  /// **'1日につき10点（最大40点）を引きます。'**
  String get factorSymptomRule;

  /// No description provided for @factorOther.
  ///
  /// In ja, this message translates to:
  /// **'その他の項目'**
  String get factorOther;

  /// No description provided for @factorSkipped.
  ///
  /// In ja, this message translates to:
  /// **'評価していません。'**
  String get factorSkipped;

  /// No description provided for @noPenalty.
  ///
  /// In ja, this message translates to:
  /// **'減点なし'**
  String get noPenalty;

  /// No description provided for @penalty.
  ///
  /// In ja, this message translates to:
  /// **'−{points}点'**
  String penalty(Object points);

  /// No description provided for @noVaccinationHistory.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定や接種の履歴がまだありません。'**
  String get noVaccinationHistory;

  /// No description provided for @addVaccinationSchedule.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定を登録する'**
  String get addVaccinationSchedule;

  /// No description provided for @scheduledOn.
  ///
  /// In ja, this message translates to:
  /// **'予定（登録済み） {date}'**
  String scheduledOn(Object date);

  /// No description provided for @recommendedOn.
  ///
  /// In ja, this message translates to:
  /// **'推奨（前回の接種の1年後） {date}'**
  String recommendedOn(Object date);

  /// No description provided for @overdueLine.
  ///
  /// In ja, this message translates to:
  /// **'期限超過：{due}'**
  String overdueLine(Object due);

  /// No description provided for @lastCompleted.
  ///
  /// In ja, this message translates to:
  /// **'前回の接種日 {date}'**
  String lastCompleted(Object date);

  /// No description provided for @chartLabel.
  ///
  /// In ja, this message translates to:
  /// **'体重の推移グラフ。{count}件、{firstDate}から{lastDate}まで。最初は{first}、最新は{latest}、最小{min}、最大{max}。'**
  String chartLabel(
    Object count,
    Object firstDate,
    Object lastDate,
    Object first,
    Object latest,
    Object min,
    Object max,
  );

  /// No description provided for @daysOverdue.
  ///
  /// In ja, this message translates to:
  /// **'{days}日超過'**
  String daysOverdue(Object days);

  /// No description provided for @today.
  ///
  /// In ja, this message translates to:
  /// **'今日'**
  String get today;

  /// No description provided for @daysLeft.
  ///
  /// In ja, this message translates to:
  /// **'あと{days}日'**
  String daysLeft(Object days);

  /// No description provided for @healthRecords.
  ///
  /// In ja, this message translates to:
  /// **'健康記録'**
  String get healthRecords;

  /// No description provided for @addRecord.
  ///
  /// In ja, this message translates to:
  /// **'記録を追加'**
  String get addRecord;

  /// No description provided for @editRecord.
  ///
  /// In ja, this message translates to:
  /// **'記録を編集'**
  String get editRecord;

  /// No description provided for @deleteRecordTitle.
  ///
  /// In ja, this message translates to:
  /// **'この記録を削除しますか？'**
  String get deleteRecordTitle;

  /// No description provided for @deleteRecordMessage.
  ///
  /// In ja, this message translates to:
  /// **'{date} の記録を削除します。元に戻せません。'**
  String deleteRecordMessage(Object date);

  /// No description provided for @recordDeleted.
  ///
  /// In ja, this message translates to:
  /// **'記録を削除しました。'**
  String get recordDeleted;

  /// No description provided for @noHealthRecords.
  ///
  /// In ja, this message translates to:
  /// **'健康記録はまだありません。\n「記録を追加」から登録できます。'**
  String get noHealthRecords;

  /// No description provided for @editRecordOn.
  ///
  /// In ja, this message translates to:
  /// **'{date}の記録を編集'**
  String editRecordOn(Object date);

  /// No description provided for @deleteRecordOn.
  ///
  /// In ja, this message translates to:
  /// **'{date}の記録を削除'**
  String deleteRecordOn(Object date);

  /// No description provided for @weightColon.
  ///
  /// In ja, this message translates to:
  /// **'体重: {weight}'**
  String weightColon(Object weight);

  /// No description provided for @symptomColon.
  ///
  /// In ja, this message translates to:
  /// **'症状: {symptom}'**
  String symptomColon(Object symptom);

  /// No description provided for @memoColon.
  ///
  /// In ja, this message translates to:
  /// **'メモ: {memo}'**
  String memoColon(Object memo);

  /// No description provided for @weightKeep.
  ///
  /// In ja, this message translates to:
  /// **'保存済みの体重は削除できません。値を入力してください。'**
  String get weightKeep;

  /// No description provided for @weightRange.
  ///
  /// In ja, this message translates to:
  /// **'体重は0〜999.99（小数は2桁まで）の数値で入力してください。'**
  String get weightRange;

  /// No description provided for @recordNeedsValue.
  ///
  /// In ja, this message translates to:
  /// **'体重・症状・メモのいずれかを入力してください。'**
  String get recordNeedsValue;

  /// No description provided for @recordSaved.
  ///
  /// In ja, this message translates to:
  /// **'記録を保存しました。'**
  String get recordSaved;

  /// No description provided for @date.
  ///
  /// In ja, this message translates to:
  /// **'日付'**
  String get date;

  /// No description provided for @weightOptional.
  ///
  /// In ja, this message translates to:
  /// **'体重（任意）'**
  String get weightOptional;

  /// No description provided for @symptomOptional.
  ///
  /// In ja, this message translates to:
  /// **'症状（任意）'**
  String get symptomOptional;

  /// No description provided for @memoOptional.
  ///
  /// In ja, this message translates to:
  /// **'メモ（任意）'**
  String get memoOptional;

  /// No description provided for @symptomTooLong.
  ///
  /// In ja, this message translates to:
  /// **'症状は255文字以内で入力してください。'**
  String get symptomTooLong;

  /// No description provided for @memoTooLong.
  ///
  /// In ja, this message translates to:
  /// **'メモは1000文字以内で入力してください。'**
  String get memoTooLong;

  /// No description provided for @pickDate.
  ///
  /// In ja, this message translates to:
  /// **'日付を選ぶ'**
  String get pickDate;

  /// No description provided for @greeting.
  ///
  /// In ja, this message translates to:
  /// **'こんにちは、{name}さん！'**
  String greeting(Object name);

  /// No description provided for @ownerFallback.
  ///
  /// In ja, this message translates to:
  /// **'飼い主'**
  String get ownerFallback;

  /// No description provided for @appIntro.
  ///
  /// In ja, this message translates to:
  /// **'Daipettoは、ペットの健康記録とワクチン接種の予定をまとめて管理するアプリです。'**
  String get appIntro;

  /// No description provided for @registerPet.
  ///
  /// In ja, this message translates to:
  /// **'ペットを登録する'**
  String get registerPet;

  /// No description provided for @myPets.
  ///
  /// In ja, this message translates to:
  /// **'マイペット'**
  String get myPets;

  /// No description provided for @vaccinationsPartialFailure.
  ///
  /// In ja, this message translates to:
  /// **'一部のワクチン接種予定を読み込めませんでした。'**
  String get vaccinationsPartialFailure;

  /// No description provided for @petVaccine.
  ///
  /// In ja, this message translates to:
  /// **'{pet}：{vaccine}'**
  String petVaccine(Object pet, Object vaccine);

  /// No description provided for @plannedDate.
  ///
  /// In ja, this message translates to:
  /// **'予定日 {date}'**
  String plannedDate(Object date);

  /// No description provided for @loadingVaccinations.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定を読み込み中'**
  String get loadingVaccinations;

  /// No description provided for @noVaccinations.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定はありません。'**
  String get noVaccinations;

  /// No description provided for @healthLoadFailed.
  ///
  /// In ja, this message translates to:
  /// **'健康記録を読み込めませんでした。\n{error}'**
  String healthLoadFailed(Object error);

  /// No description provided for @loadingHealth.
  ///
  /// In ja, this message translates to:
  /// **'健康記録を読み込み中'**
  String get loadingHealth;

  /// No description provided for @noHealthSummary.
  ///
  /// In ja, this message translates to:
  /// **'健康記録はまだありません。'**
  String get noHealthSummary;

  /// No description provided for @noChange.
  ///
  /// In ja, this message translates to:
  /// **'前回から変化なし'**
  String get noChange;

  /// No description provided for @weightDiff.
  ///
  /// In ja, this message translates to:
  /// **'前回より {diff}'**
  String weightDiff(Object diff);

  /// No description provided for @noWeightRecord.
  ///
  /// In ja, this message translates to:
  /// **'体重の記録はまだありません。'**
  String get noWeightRecord;

  /// No description provided for @symptomOn.
  ///
  /// In ja, this message translates to:
  /// **'症状 {symptom}（{date}）'**
  String symptomOn(Object symptom, Object date);

  /// No description provided for @unreadLoadFailed.
  ///
  /// In ja, this message translates to:
  /// **'通知を読み込めませんでした。{error}（タップで再試行）'**
  String unreadLoadFailed(Object error);

  /// No description provided for @checkingNotifications.
  ///
  /// In ja, this message translates to:
  /// **'通知を確認中…'**
  String get checkingNotifications;

  /// No description provided for @unreadCount.
  ///
  /// In ja, this message translates to:
  /// **'未読の通知 {count}件'**
  String unreadCount(Object count);

  /// No description provided for @typeDog.
  ///
  /// In ja, this message translates to:
  /// **'犬'**
  String get typeDog;

  /// No description provided for @typeCat.
  ///
  /// In ja, this message translates to:
  /// **'猫'**
  String get typeCat;

  /// No description provided for @typeRabbit.
  ///
  /// In ja, this message translates to:
  /// **'うさぎ'**
  String get typeRabbit;

  /// No description provided for @typeHamster.
  ///
  /// In ja, this message translates to:
  /// **'ハムスター'**
  String get typeHamster;

  /// No description provided for @typeBird.
  ///
  /// In ja, this message translates to:
  /// **'鳥'**
  String get typeBird;

  /// No description provided for @typeOther.
  ///
  /// In ja, this message translates to:
  /// **'その他'**
  String get typeOther;

  /// No description provided for @male.
  ///
  /// In ja, this message translates to:
  /// **'オス'**
  String get male;

  /// No description provided for @female.
  ///
  /// In ja, this message translates to:
  /// **'メス'**
  String get female;

  /// No description provided for @petDetail.
  ///
  /// In ja, this message translates to:
  /// **'ペット詳細'**
  String get petDetail;

  /// No description provided for @editPet.
  ///
  /// In ja, this message translates to:
  /// **'ペット情報を編集'**
  String get editPet;

  /// No description provided for @deletePetTitle.
  ///
  /// In ja, this message translates to:
  /// **'{name}を削除しますか？'**
  String deletePetTitle(Object name);

  /// No description provided for @deletePetMessage.
  ///
  /// In ja, this message translates to:
  /// **'このペットの記録と接種の予定も削除し、通知を消します。元に戻せません。'**
  String get deletePetMessage;

  /// No description provided for @petDeleted.
  ///
  /// In ja, this message translates to:
  /// **'ペットを削除しました。'**
  String get petDeleted;

  /// No description provided for @name.
  ///
  /// In ja, this message translates to:
  /// **'名前'**
  String get name;

  /// No description provided for @petType.
  ///
  /// In ja, this message translates to:
  /// **'種類'**
  String get petType;

  /// No description provided for @breed.
  ///
  /// In ja, this message translates to:
  /// **'品種'**
  String get breed;

  /// No description provided for @birthDate.
  ///
  /// In ja, this message translates to:
  /// **'生年月日'**
  String get birthDate;

  /// No description provided for @age.
  ///
  /// In ja, this message translates to:
  /// **'年齢'**
  String get age;

  /// No description provided for @gender.
  ///
  /// In ja, this message translates to:
  /// **'性別'**
  String get gender;

  /// No description provided for @weight.
  ///
  /// In ja, this message translates to:
  /// **'登録時の体重'**
  String get weight;

  /// No description provided for @neutering.
  ///
  /// In ja, this message translates to:
  /// **'不妊手術'**
  String get neutering;

  /// No description provided for @done.
  ///
  /// In ja, this message translates to:
  /// **'済み'**
  String get done;

  /// No description provided for @notDone.
  ///
  /// In ja, this message translates to:
  /// **'未実施'**
  String get notDone;

  /// No description provided for @microchip.
  ///
  /// In ja, this message translates to:
  /// **'マイクロチップ番号'**
  String get microchip;

  /// No description provided for @deleting.
  ///
  /// In ja, this message translates to:
  /// **'削除中…'**
  String get deleting;

  /// No description provided for @deletePet.
  ///
  /// In ja, this message translates to:
  /// **'このペットを削除'**
  String get deletePet;

  /// No description provided for @vaccinationsFetchFailed.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定を取得できませんでした。'**
  String get vaccinationsFetchFailed;

  /// No description provided for @noUpcoming.
  ///
  /// In ja, this message translates to:
  /// **'予定はありません。'**
  String get noUpcoming;

  /// No description provided for @unsupportedValue.
  ///
  /// In ja, this message translates to:
  /// **'登録済みの値はこのアプリで未対応です。選び直さなければそのまま保存します。'**
  String get unsupportedValue;

  /// No description provided for @petRegistered.
  ///
  /// In ja, this message translates to:
  /// **'ペットを登録しました。'**
  String get petRegistered;

  /// No description provided for @saved.
  ///
  /// In ja, this message translates to:
  /// **'保存しました。'**
  String get saved;

  /// No description provided for @petNewTitle.
  ///
  /// In ja, this message translates to:
  /// **'ペット登録'**
  String get petNewTitle;

  /// No description provided for @petEditTitle.
  ///
  /// In ja, this message translates to:
  /// **'ペット編集'**
  String get petEditTitle;

  /// No description provided for @nameRequiredLabel.
  ///
  /// In ja, this message translates to:
  /// **'名前（必須）'**
  String get nameRequiredLabel;

  /// No description provided for @nameRequired.
  ///
  /// In ja, this message translates to:
  /// **'名前を入力してください。'**
  String get nameRequired;

  /// No description provided for @nameTooLong.
  ///
  /// In ja, this message translates to:
  /// **'名前は50文字以内で入力してください。'**
  String get nameTooLong;

  /// No description provided for @breedTooLong.
  ///
  /// In ja, this message translates to:
  /// **'品種は100文字以内で入力してください。'**
  String get breedTooLong;

  /// No description provided for @clearBirthDate.
  ///
  /// In ja, this message translates to:
  /// **'生年月日をクリア'**
  String get clearBirthDate;

  /// No description provided for @petWeightInvalid.
  ///
  /// In ja, this message translates to:
  /// **'体重は整数3桁・小数2桁までの0以上の数値で入力してください。'**
  String get petWeightInvalid;

  /// No description provided for @neutered.
  ///
  /// In ja, this message translates to:
  /// **'不妊手術済み'**
  String get neutered;

  /// No description provided for @microchipTooLong.
  ///
  /// In ja, this message translates to:
  /// **'マイクロチップ番号は15文字以内で入力してください。'**
  String get microchipTooLong;

  /// No description provided for @register.
  ///
  /// In ja, this message translates to:
  /// **'登録する'**
  String get register;

  /// No description provided for @saveAction.
  ///
  /// In ja, this message translates to:
  /// **'保存する'**
  String get saveAction;

  /// No description provided for @ageMonths.
  ///
  /// In ja, this message translates to:
  /// **'{months}か月'**
  String ageMonths(Object months);

  /// No description provided for @ageYears.
  ///
  /// In ja, this message translates to:
  /// **'{years}歳'**
  String ageYears(Object years);

  /// No description provided for @ageYearsMonths.
  ///
  /// In ja, this message translates to:
  /// **'{years}歳{months}か月'**
  String ageYearsMonths(Object years, Object months);

  /// No description provided for @noPets.
  ///
  /// In ja, this message translates to:
  /// **'ペットが登録されていません。'**
  String get noPets;

  /// No description provided for @breedUnregistered.
  ///
  /// In ja, this message translates to:
  /// **'品種未登録'**
  String get breedUnregistered;

  /// No description provided for @statusScheduled.
  ///
  /// In ja, this message translates to:
  /// **'予定'**
  String get statusScheduled;

  /// No description provided for @statusCompleted.
  ///
  /// In ja, this message translates to:
  /// **'完了'**
  String get statusCompleted;

  /// No description provided for @statusCancelled.
  ///
  /// In ja, this message translates to:
  /// **'中止'**
  String get statusCancelled;

  /// No description provided for @completedPickerHelp.
  ///
  /// In ja, this message translates to:
  /// **'接種日を選択'**
  String get completedPickerHelp;

  /// No description provided for @completeVaccination.
  ///
  /// In ja, this message translates to:
  /// **'接種完了'**
  String get completeVaccination;

  /// No description provided for @completedDone.
  ///
  /// In ja, this message translates to:
  /// **'接種完了を登録しました。'**
  String get completedDone;

  /// No description provided for @reschedulePickerHelp.
  ///
  /// In ja, this message translates to:
  /// **'新しい接種予定日を選択'**
  String get reschedulePickerHelp;

  /// No description provided for @reschedule.
  ///
  /// In ja, this message translates to:
  /// **'再登録'**
  String get reschedule;

  /// No description provided for @rescheduled.
  ///
  /// In ja, this message translates to:
  /// **'予定を再登録しました。'**
  String get rescheduled;

  /// No description provided for @cancelScheduleTitle.
  ///
  /// In ja, this message translates to:
  /// **'予定を中止しますか？'**
  String get cancelScheduleTitle;

  /// No description provided for @cancelScheduleMessage.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」の予定を中止します。'**
  String cancelScheduleMessage(Object name);

  /// No description provided for @cancelScheduleOk.
  ///
  /// In ja, this message translates to:
  /// **'中止する'**
  String get cancelScheduleOk;

  /// No description provided for @scheduleCancelled.
  ///
  /// In ja, this message translates to:
  /// **'予定を中止しました。'**
  String get scheduleCancelled;

  /// No description provided for @deleteScheduleTitle.
  ///
  /// In ja, this message translates to:
  /// **'予定を削除しますか？'**
  String get deleteScheduleTitle;

  /// No description provided for @deleteScheduleMessage.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」とその通知を削除します。元に戻せません。'**
  String deleteScheduleMessage(Object name);

  /// No description provided for @scheduleDeleted.
  ///
  /// In ja, this message translates to:
  /// **'予定を削除しました。'**
  String get scheduleDeleted;

  /// No description provided for @addSchedule.
  ///
  /// In ja, this message translates to:
  /// **'予定を追加'**
  String get addSchedule;

  /// No description provided for @noSchedules.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定はまだありません。\n「予定を追加」から登録できます。'**
  String get noSchedules;

  /// No description provided for @reminderInfo.
  ///
  /// In ja, this message translates to:
  /// **'接種予定日が7日以内になると、朝9時に一度だけ通知でお知らせします。'**
  String get reminderInfo;

  /// No description provided for @completedOn.
  ///
  /// In ja, this message translates to:
  /// **'接種日 {date}'**
  String completedOn(Object date);

  /// No description provided for @completeSemantics.
  ///
  /// In ja, this message translates to:
  /// **'{name}の接種完了'**
  String completeSemantics(Object name);

  /// No description provided for @cancelAction.
  ///
  /// In ja, this message translates to:
  /// **'中止'**
  String get cancelAction;

  /// No description provided for @cancelSemantics.
  ///
  /// In ja, this message translates to:
  /// **'{name}を中止'**
  String cancelSemantics(Object name);

  /// No description provided for @rescheduleSemantics.
  ///
  /// In ja, this message translates to:
  /// **'{name}を再登録'**
  String rescheduleSemantics(Object name);

  /// No description provided for @deleteSemantics.
  ///
  /// In ja, this message translates to:
  /// **'{name}を削除'**
  String deleteSemantics(Object name);

  /// No description provided for @addScheduleTitle.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン接種予定を追加'**
  String get addScheduleTitle;

  /// No description provided for @registerAction.
  ///
  /// In ja, this message translates to:
  /// **'登録'**
  String get registerAction;

  /// No description provided for @scheduleRegistered.
  ///
  /// In ja, this message translates to:
  /// **'予定を登録しました。'**
  String get scheduleRegistered;

  /// No description provided for @vaccineName.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン名（必須）'**
  String get vaccineName;

  /// No description provided for @vaccineNameHint.
  ///
  /// In ja, this message translates to:
  /// **'例: 混合ワクチン、狂犬病'**
  String get vaccineNameHint;

  /// No description provided for @vaccineNameRequired.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン名を入力してください。'**
  String get vaccineNameRequired;

  /// No description provided for @vaccineNameTooLong.
  ///
  /// In ja, this message translates to:
  /// **'ワクチン名は100文字以内で入力してください。'**
  String get vaccineNameTooLong;

  /// No description provided for @scheduleDate.
  ///
  /// In ja, this message translates to:
  /// **'接種予定日'**
  String get scheduleDate;

  /// No description provided for @itemActions.
  ///
  /// In ja, this message translates to:
  /// **'{name}の操作'**
  String itemActions(Object name);

  /// No description provided for @recordActions.
  ///
  /// In ja, this message translates to:
  /// **'{date}の記録の操作'**
  String recordActions(Object date);

  /// No description provided for @edit.
  ///
  /// In ja, this message translates to:
  /// **'編集'**
  String get edit;

  /// No description provided for @scoringRules.
  ///
  /// In ja, this message translates to:
  /// **'点数の決まり方'**
  String get scoringRules;

  /// No description provided for @signUpTitle.
  ///
  /// In ja, this message translates to:
  /// **'会員登録'**
  String get signUpTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ja', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
