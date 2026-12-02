# Flutterで試す A2UI v1.0

架空の近所譲渡アプリ「**ちかく譲る**」のデモです。棚について相談すると、端末内ルールが A2UI v1.0 メッセージを作り、公式 Flutter レンダラーの `A2uiSurface` が棚の詳細画面の受け渡し欄を更新します。

## 起動

Flutter 3.50.1（Dart 3.14.0）と iOS / Android シミュレータを用意します。

```sh
flutter pub get
./tool/launch_ios.sh
```

1. 「**自転車で運べるかな**」と送信すると、棚板の長さを先に表示し、荷台と固定方法の確認事項を追加します。
2. 「**分解して運びたい**」と送信すると、分解の可否が先に表示され、玄関前での受け渡し案に切り替わります。数値と受け渡し案は架空のデモデータです。
3. 受け渡し欄の **受け渡し内容を確認** を押すと、A2UIの操作イベントで確認画面が開きます。**この内容で合意（デモ）** でアプリ内の状態を更新します。
4. **A2UIの通信内容を見る** では受信JSONと操作イベントを確認できます。受け渡し欄の表示文だけを更新しても、取引の状態は確認画面の操作まで下書きのままです。

## コード

- [listing_agent.dart](lib/listing_agent.dart) は相談内容から受け渡し欄を構成する A2UI メッセージを作ります。
- [listing_controller.dart](lib/listing_controller.dart) はメッセージを `MessageProcessor` に渡し、アクションの値から受け渡しの下書きを作ります。
- [main.dart](lib/main.dart) は受け渡し欄の `A2uiSurface` とアプリの固定確認画面を各画面に配置します。

## 検証

```sh
flutter analyze
flutter test
```

```sh
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/listing_flow_test.dart -d <端末ID>
```
