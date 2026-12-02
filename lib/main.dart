import 'dart:convert';

import 'package:a2ui_flutter/a2ui_flutter.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'listing_agent.dart';
import 'listing_assistant_island.dart';
import 'listing_controller.dart';

void main() => runApp(const ListingApp());

class ListingApp extends StatelessWidget {
  const ListingApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ちかく譲る',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff386351),
        surface: const Color(0xfff8f7f1),
      ),
    ),
    home: const ListingPage(),
  );
}

class ListingPage extends StatefulWidget {
  const ListingPage({super.key});

  @override
  State<ListingPage> createState() => _ListingPageState();
}

class _ListingPageState extends State<ListingPage> {
  late final listing = ListingController(onReview: _confirm);

  void _handleIslandPrompt(String text) {
    _dismissKeyboard();
    listing.submitAssistantPrompt(text);
    final message = listing.feedback;
    if (message != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  void dispose() {
    listing.dispose();
    super.dispose();
  }

  void _confirm(HandoverDraft draft) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => HandoverReview(
          draft: draft,
          onPublish: () {
            listing.publish(draft);
            Navigator.of(routeContext).pop();
          },
        ),
      ),
    );
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listing,
    builder: (context, _) {
      final draft = listing.draft ?? listing.initialPreview;
      final published = listing.published;
      final surface = listing.surface;
      final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
      final detailsTransition = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180);
      final islandReserve = !published ? 132.0 : 0.0;
      return Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          title: const Text('ちかく譲る'),
          actions: [
            IconButton(
              tooltip: 'デモを最初から試す',
              onPressed: listing.reset,
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
        body: GestureDetector(
          onTap: _dismissKeyboard,
          behavior: HitTestBehavior.translucent,
          child: SafeArea(
            top: false,
            child: Stack(
              children: [
                ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    24 + islandReserve + bottomInset,
                  ),
                  children: [
                    Row(
                      children: [
                        Icon(
                          published
                              ? Icons.check_circle_outline
                              : Icons.handshake_outlined,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          liveRegion: true,
                          child: Text(published ? '受け渡し合意済み（デモ）' : '譲渡の下書き'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TransferItemPhoto(item: draft.item),
                    const SizedBox(height: 12),
                    Text(
                      draft.item.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 20),
                    Semantics(
                      header: true,
                      child: Text(
                        '受け渡し',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedSize(
                      alignment: Alignment.topCenter,
                      duration: detailsTransition,
                      curve: Curves.easeOut,
                      child: !published && surface != null
                          ? A2uiSurface(
                              key: ObjectKey(surface),
                              surface: surface,
                            )
                          : _HandoverFacts(draft: draft),
                    ),
                    if (listing.rendererError case final error?) ...[
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        child: Text('レンダラーがメッセージを拒否しました。\n$error'),
                      ),
                    ],
                    if (listing.inbound.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _A2uiMessageInspector(
                        listing: listing,
                        published: published,
                      ),
                    ],
                  ],
                ),
                if (!published)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: bottomInset + 10,
                    child: ListingAssistantIsland(
                      enabled: !published,
                      onSubmit: _handleIslandPrompt,
                      onPickExample: _handleIslandPrompt,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class HandoverPreview extends StatelessWidget {
  const HandoverPreview({super.key, required this.draft});

  final HandoverDraft draft;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('取引アプリでの確認画面', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      TransferItemPhoto(item: draft.item),
      const SizedBox(height: 16),
      Text(draft.item.name, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      _HandoverFacts(draft: draft),
    ],
  );
}

class _HandoverFacts extends StatelessWidget {
  const _HandoverFacts({required this.draft});

  final HandoverDraft draft;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _FactRow(label: '分解の可否', value: draft.disassembleLabel),
      _FactRow(label: '一番長い部材', value: draft.longestPartLabel),
      _FactRow(label: '受け渡し方法', value: draft.handoverMethod),
    ],
  );
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class TransferItemPhoto extends StatelessWidget {
  const TransferItemPhoto({super.key, required this.item});

  final TransferItem item;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: AspectRatio(
      aspectRatio: 4 / 3,
      child: Image.asset(item.asset, fit: BoxFit.cover),
    ),
  );
}

class _A2uiMessageInspector extends StatelessWidget {
  const _A2uiMessageInspector({required this.listing, required this.published});

  final ListingController listing;
  final bool published;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: const PageStorageKey('message_inspector'),
    title: const Text('A2UIの通信内容を見る'),
    childrenPadding: const EdgeInsets.all(12),
    children: [
      if (!published) ...[
        OutlinedButton(
          onPressed: listing.showPublishedText,
          child: const Text('アシスタント内だけ「受け渡し合意済み」と表示'),
        ),
        OutlinedButton(
          onPressed: listing.sendUnknownComponent,
          child: const Text('未登録の部品を送る'),
        ),
      ],
      const Text('受信JSON'),
      _JsonBlock(value: listing.inbound),
      const SizedBox(height: 12),
      const Text('送信イベント'),
      _JsonBlock(value: listing.outbound),
    ],
  );
}

class HandoverReview extends StatelessWidget {
  const HandoverReview({
    super.key,
    required this.draft,
    required this.onPublish,
  });

  final HandoverDraft draft;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('受け渡し内容を確認')),
    body: SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HandoverPreview(draft: draft),
          const SizedBox(height: 24),
          FilledButton(onPressed: onPublish, child: const Text('この内容で合意（デモ）')),
        ],
      ),
    ),
  );
}

class _JsonBlock extends StatelessWidget {
  const _JsonBlock({required this.value});

  final Object? value;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: SelectionArea(
      child: Text(
        value == null
            ? 'イベントはまだありません。'
            : const JsonEncoder.withIndent('  ').convert(value),
        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
      ),
    ),
  );
}
