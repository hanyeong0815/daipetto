# Daipetto モバイルアプリ（Flutter / Android・iOS）

ペットの健康記録・ワクチン接種予定・通知・分析を扱うアプリです。業務API（Spring）だけを呼びます。
Flutter 3.47.4 / Dart 3.13.3。画面の仕様は `docs/05_Screen_Design*.md` を参照してください。

```bash
flutter pub get
flutter run                                  # 先にバックエンドを起動する（リポジトリ直下の README）
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080
flutter analyze
flutter test
python integration_test/run.py --help           # 実APIへの通しテスト（使い捨てのDBとエミュレーターが必要）
flutter build apk --release --dart-define=API_BASE_URL=https://...
```

- 接続先の指定が無い debug ビルドは、Android が `http://10.0.2.2:8080`（エミュレーター）、iOS が `http://localhost:8080`
- release ビルドは `API_BASE_URL` の指定が必須（https のみ）
- Android のリリース署名は `android/key.properties` を置くと使う。無ければ debug 鍵で署名する（動作確認用。ストアには出せない）。鍵とこのファイルはコミットしない

  ```properties
  storeFile=C:/path/to/upload-keystore.jks
  storePassword=...
  keyAlias=upload
  keyPassword=...
  ```

- アプリアイコンは Fluent Emoji（MIT）の犬の顔に、首輪の緑 `#00593B` の背景を付けたもの
- Android はエミュレーター（API 34）で確認済み、実機は未確認。iOS は未ビルド（Mac と Xcode が必要）
- go_router は 17 系に固定する（18 系は material_ui パッケージが別途必要で、無いと画面遷移アニメーションが失われる）

## iOS（Mac）

Xcode（iOS 15.0 以上のシミュレーター）と `flutter doctor` の確認を済ませ、Mac でバックエンドを起動してから実行する。

```bash
flutter pub get
open -a Simulator
flutter run                                  # http://localhost:8080 に接続する
flutter build ios --debug --no-codesign      # 署名なしのビルド確認
```

実機では `open ios/Runner.xcworkspace` で自分の署名チームを選び、`--dart-define=API_BASE_URL=http://<MacのIP>:8080` を付けて debug で実行する。

ログイン情報の保存が Keychain のエラーで失敗する場合は、Xcode の Runner に Keychain Sharing を追加する。

確認する項目: 会員登録・ログイン、アプリ再起動後のログイン維持（Keychain）、ログアウト、退会、日付選択、日本語・韓国語の表示、セーフエリア、スワイプで戻る操作。次の2点は Windows では確認できていない。

- ダークモードで起動したとき、起動画面が白く光らない（`LaunchBackground.colorset`）
- 設定アプリの Daipetto に言語の項目があり、日本語と韓国語だけが出る。英語も出る場合は、Xcode の Project → Info → Localizations と開発言語（`developmentRegion`、現在は `en`）を見直す

## 表示言語

日本語（既定）と韓国語。端末の言語に従う。

- **画面に出す新しい文言は、必ず `lib/l10n/app_ja.arb` と `lib/l10n/app_ko.arb` の両方に追加する。** Dart に直接書かない（`test/l10n_test.dart` が確認する）
- 使うときは `context.l10n.xxx`。画面の状態には文言ではなく元の値（エラーなど）を持ち、表示の時点で文言にする
- `flutter gen-l10n`（`flutter pub get` でも実行される）が `lib/l10n/*.dart` を作る。生成したファイルもコミットする
- サーバーに code や入力チェックの文言を追加したら `lib/core/api/server_error_text.dart` も更新する
- 利用規約とプライバシーポリシーは `lib/features/auth/legal_text_ja.dart` と `legal_text_ko.dart`。どちらも正式な文書なので、必ず両方を同じ内容に変更する

## 構成

```
lib/
├── core/       # API・設定・日付（JST）・ルーティング・認証セッション・テーマ・共通部品
└── features/   # auth / home / pets / health / vaccinations / analysis / notifications / settings / admin
```
