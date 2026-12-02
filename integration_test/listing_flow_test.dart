import 'dart:convert';

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_sample/listing_agent.dart';
import 'package:a2ui_sample/main.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('confirms bicycle handover after A2UI bundle', (tester) async {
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

    expect(find.text('未確認'), findsWidgets);
    expect(find.text('受け渡し'), findsOneWidget);

    Future<void> submit(String query) async {
      final islandInput = find.byKey(const ValueKey('assistant_island_input'));
      await tester.enterText(islandInput, query);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('assistant_island_send')));
      await tester.pumpAndSettle();
    }

    final surface = find.byType(A2uiSurface);
    Finder surfaceText(String text) =>
        find.descendant(of: surface, matching: find.text(text));
    const transportNote = '運ぶ前に、荷台に収まるかと固定方法を確認してください。';

    await submit('分解して運びたい');
    await reveal(surfaceText('受け渡し方法：分解して玄関前で受け渡し'));
    expect(surfaceText(transportNote), findsNothing);

    await tester.tap(find.byTooltip('相談の例'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('自転車で運べるかな').first);
    await tester.pumpAndSettle();
    await reveal(surfaceText('自転車での搬入条件を整理しました。'));
    expect(surfaceText('一番長い部材：120cm（棚板）'), findsOneWidget);
    expect(surfaceText('分解の可否：可（ボルト留め）'), findsOneWidget);
    expect(surfaceText(transportNote), findsOneWidget);
    expect(
      find.descendant(of: surface, matching: find.byType(Card)),
      findsNothing,
    );
    await reveal(find.text('受け渡し'));
    await screenshot('selection');

    await press('A2UIの通信内容を見る');
    final inbound = find.byWidgetPredicate(
      (widget) =>
          widget is Text && (widget.data?.contains('createSurface') ?? false),
    );
    await reveal(inbound);
    expect(inbound, findsOneWidget);

    await press('アシスタント内だけ「受け渡し合意済み」と表示');
    final statusUpdate = find.byWidgetPredicate(
      (widget) =>
          widget is Text && (widget.data?.contains('updateDataModel') ?? false),
    );
    await reveal(statusUpdate);
    final update = jsonDecode(tester.widget<Text>(statusUpdate).data!) as List;
    expect(update, hasLength(5));
    expect(update.last, {
      'version': '1.0',
      'updateDataModel': {
        'surfaceId': listingSurface,
        'path': '/status',
        'value': '受け渡し合意済み',
      },
    });
    await reveal(surfaceText('受け渡し合意済み'));
    expect(find.text('受け渡し合意済み（デモ）'), findsNothing);

    await press('A2UIの通信内容を見る');
    await press('受け渡し内容を確認');
    expect(find.text('120cm'), findsOneWidget);
    await reveal(find.text('この内容で合意（デモ）'));
    await screenshot('review');
    await press('この内容で合意（デモ）');
    await reveal(find.text('受け渡し合意済み（デモ）'));
    await screenshot('published');

    await press('A2UIの通信内容を見る');
    final outbound = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          (widget.data?.contains('"sourceComponentId"') ?? false),
    );
    await reveal(outbound);
    final event = jsonDecode(tester.widget<Text>(outbound).data!) as Map;
    expect(event['action']['name'], confirmHandoverEvent);
    expect(event['action']['context'], {
      'item_shelf': true,
      'can_disassemble': true,
      'longest_cm': 120,
      'handover_method': '自転車後部に分解して積載（近所で受け渡し）',
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
