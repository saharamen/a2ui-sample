import 'dart:convert';

import 'package:a2ui_sample/main.dart';
import 'package:flutter/foundation.dart';
// a2ui_flutter 0.5.0 uses the Material widgets bundled with Flutter.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('selects one item, inspects the event and publishes at 800 yen', (
    tester,
  ) async {
    await tester.pumpWidget(const ListingApp());
    await tester.pumpAndSettle();

    Future<void> reveal(Finder finder) async {
      if (finder.evaluate().isEmpty) {
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        scrollable.position.jumpTo(0);
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    Future<void> press(String label) async {
      final finder = find.text(label);
      await reveal(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    var converted = false;
    Future<void> screenshot(String name) async {
      if (!const bool.fromEnvironment('CAPTURE_SCREENSHOTS')) return;
      if (!converted && defaultTargetPlatform == TargetPlatform.android) {
        await binding.convertFlutterSurfaceToImage();
        converted = true;
        await tester.pumpAndSettle();
      }
      await binding.takeScreenshot(name);
    }

    await press('上着だけ先に売りたい');
    await press('オリーブのスウェット（120cm）');
    await reveal(find.text('この内容を出品に反映'));
    await screenshot('selection');
    await press('この内容を出品に反映');
    await reveal(find.text('1点を出品案に入れました。'));

    await press('A2UIの通信内容を見る');
    final event = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          (widget.data?.contains('apply_listing_selection') ?? false),
    );
    await reveal(event);
    final json = jsonDecode(tester.widget<Text>(event).data!) as Map;
    expect(json['action']['context'], {
      'photo_101': true,
      'photo_102': false,
      'photo_103': false,
    });
    debugPrint('A2UI_OUTBOUND ${jsonEncode(json)}');

    await press('アシスタント内だけ「出品済み」と表示');
    final statusUpdate = find.byWidgetPredicate(
      (widget) =>
          widget is Text && (widget.data?.contains('updateDataModel') ?? false),
    );
    await reveal(statusUpdate);
    final update = jsonDecode(tester.widget<Text>(statusUpdate).data!) as List;
    expect(update, [
      {
        'version': '1.0',
        'updateDataModel': {
          'surfaceId': 'listing',
          'path': '/status',
          'value': '出品済み',
        },
      },
    ]);
    debugPrint('A2UI_INBOUND ${jsonEncode(update.single)}');

    final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
    list.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('下書き'), findsOneWidget);
    await reveal(find.text('出品済み'));

    final price = find.byKey(const ValueKey('price_input'));
    await reveal(price);
    await tester.enterText(price, '800円にして');
    await reveal(find.byTooltip('価格の変更を送る'));
    await tester.tap(find.byTooltip('価格の変更を送る'));
    await tester.pumpAndSettle();

    await press('公開内容を確認');
    await reveal(find.text('販売価格　800円'));
    expect(find.text('青いジップパーカー'), findsOneWidget);
    expect(find.text('オリーブのスウェット'), findsNothing);
    await screenshot('review');
    await press('デモとして公開');
    final home = tester.state<ScrollableState>(find.byType(Scrollable).first);
    home.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('公開済み（デモ）'), findsOneWidget);
    await screenshot('published');
  });
}
