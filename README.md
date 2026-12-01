# Flutterで試す A2UI v1.0

架空のフリマアプリ「こどもクローゼット」で、子ども服の出品候補を選ぶデモです。端末内のルールがA2UIメッセージを返し、Flutterの公式レンダラーが操作できる画面を描画します。商品画像も同梱しているので、アプリの操作にアカウントやAPIキーは不要です。

## 起動

Flutter 3.50.1（Dart 3.14.0）と、AndroidエミュレーターまたはiOSシミュレーターを用意します。iOSのビルドにはmacOSとXcodeが必要です。

```sh
flutter pub get
flutter devices
flutter run -d <端末ID>
```

1. **上着だけ先に売りたい** を押すと、パーカーとスウェットが選ばれます。
2. スウェットのチェックを外し、**この内容を出品に反映** を押します。パーカー1点が出品案に入ります。
3. **価格の変更** に `800円にして` と入力して送信します。
4. **公開内容を確認** を開いて、写真1枚と800円を確かめます。**デモとして公開** を押すとアプリ内の表示が「公開済み（デモ）」になります。

**A2UIの通信内容を見る** を開くと、最後に受信したメッセージと、ボタンを押した時点の `action.context` を確認できます。候補を表示した直後に開けば、初回の3メッセージが見られます。**アシスタント内だけ「出品済み」と表示** は `/status` だけを更新します。**未登録の部品を送る** はレンダラーのエラーを表示します。

## 動作確認

Android 17のエミュレーターとiOS 27.2のiPhone 18 Proシミュレーターで、候補の選択から800円での模擬公開まで確認しました。

| 環境 | 候補を選択 | 購入者向けの確認画面 |
| --- | --- | --- |
| Android | [選択画面](docs/screenshots/android-selection.png) | [公開確認](docs/screenshots/android-review.png) |
| iOS | [選択画面](docs/screenshots/ios-selection.png) | [公開確認](docs/screenshots/ios-review.png) |

## コード

- [listing_agent.dart](lib/listing_agent.dart) は条件に応じてA2UI v1.0のメッセージを組み立てます。
- [listing_controller.dart](lib/listing_controller.dart) は `MessageProcessor` にメッセージを渡し、イベントを検証して出品案を更新します。
- [main.dart](lib/main.dart) は `A2uiSurface` と、アプリが管理する固定の確認画面を配置します。

## 検証

```sh
flutter analyze
flutter test
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/listing_flow_test.dart \
  --dart-define=CAPTURE_SCREENSHOTS=true -d <端末ID>
```

スクリーンショットは `build/screenshots/` に保存されます。続けて別の端末で撮る場合は、環境変数 `A2UI_SCREENSHOTS` で保存先を変えられます。

デモで使うメッセージを公式のv1.0スキーマでも検証できます。このチェックにはNode.jsとスキーマ取得用のネット接続が必要です。

```sh
npm --prefix tool ci
mkdir -p build
dart tool/dump_messages.dart > build/a2ui-messages.json
node tool/verify_schema.mjs build/a2ui-messages.json
```

## 出典

- 商品写真は[前回のWebデモの記事](https://qiita.com/items/88b99afc5bb940dafcc3)で使用したImageGenの生成サンプルを切り出したものです。
- [A2UIクライアント統合ガイド](https://a2ui.org/guides/client-integration/)
- [a2ui_flutter 0.5.0](https://pub.dev/packages/a2ui_flutter/versions/0.5.0)
- [a2ui_core 0.9.0](https://pub.dev/packages/a2ui_core/versions/0.9.0)
