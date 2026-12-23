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
- release ビルドは `API_BASE_URL` の指定が必須（https のみ）。署名鍵は未設定で、Android は debug 鍵で署名する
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

確認する項目: 会員登録・ログイン、アプリ再起動後のログイン維持（Keychain）、ログアウト、日付選択、日本語表示、セーフエリア、スワイプで戻る操作。

## 構成

```
lib/
├── core/       # API・設定・日付（JST）・ルーティング・認証セッション・テーマ・共通部品
└── features/   # auth / home / pets / health / vaccinations / analysis / notifications / settings / admin
```
