import 'dart:convert';

import 'package:a2ui_flutter/a2ui_flutter.dart';
// a2ui_flutter 0.5.0 uses the Material widgets bundled with Flutter.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'listing_agent.dart';
import 'listing_controller.dart';

void main() => runApp(const ListingApp());

class ListingApp extends StatelessWidget {
  const ListingApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'こどもクローゼット',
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
  final listing = ListingController();
  final priceInput = TextEditingController();

  @override
  void dispose() {
    priceInput.dispose();
    listing.dispose();
    super.dispose();
  }

  void _confirm(ListingDraft draft) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => ListingReview(
          draft: draft,
          onPublish: () {
            listing.publish(draft);
            Navigator.of(routeContext).pop();
          },
        ),
      ),
    );
  }

  void _submitPrice(String value) {
    FocusScope.of(context).unfocus();
    listing.changePrice(value);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listing,
    builder: (context, _) {
      final draft = listing.draft;
      final surface = listing.surface;
      final published = listing.published;
      return Scaffold(
        appBar: AppBar(
          title: const Text('こどもクローゼット'),
          actions: [
            IconButton(
              tooltip: 'デモを最初から試す',
              onPressed: () {
                priceInput.clear();
                listing.reset();
              },
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'まとめ売りの出品',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    published
                        ? Icons.check_circle_outline
                        : Icons.edit_outlined,
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(published ? '公開済み（デモ）' : '下書き'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const GarmentPhotos(items: Garment.values),
              const SizedBox(height: 20),
              Text('出品アシスタント', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              const Text('条件を選んで、候補を写真と見比べながら調整できます。'),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final request in ListingRequest.values)
                      OutlinedButton(
                        onPressed: published
                            ? null
                            : () => listing.request(request),
                        child: Text(request.label),
                      ),
                  ],
                ),
              ),
              if (surface != null && !published) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: A2uiSurface(
                      key: ObjectKey(surface),
                      surface: surface,
                    ),
                  ),
                ),
              ],
              if (draft != null && !published) ...[
                const SizedBox(height: 16),
                Text(
                  '出品案　${draft.items.length}点・${draft.price}円',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('price_input'),
                  controller: priceInput,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _submitPrice,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: '価格の変更',
                    hintText: '800円にして',
                    suffixIcon: IconButton(
                      tooltip: '価格の変更を送る',
                      onPressed: () => _submitPrice(priceInput.text),
                      icon: const Icon(Icons.send_outlined),
                    ),
                  ),
                ),
              ],
              if (listing.feedback case final feedback?) ...[
                const SizedBox(height: 8),
                Semantics(liveRegion: true, child: Text(feedback)),
              ],
              if (!published) ...[
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('review_listing'),
                  onPressed: draft == null ? null : () => _confirm(draft),
                  child: const Text('公開内容を確認'),
                ),
              ],
              if (listing.rendererError case final error?) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text('レンダラーがメッセージを拒否しました。\n$error'),
                ),
              ],
              if (surface != null) ...[
                const SizedBox(height: 8),
                ExpansionTile(
                  key: const PageStorageKey('message_inspector'),
                  title: const Text('A2UIの通信内容を見る'),
                  childrenPadding: const EdgeInsets.all(12),
                  children: [
                    if (!published) ...[
                      OutlinedButton(
                        onPressed: listing.showPublishedText,
                        child: const Text('アシスタント内だけ「出品済み」と表示'),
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
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class ListingReview extends StatelessWidget {
  const ListingReview({
    super.key,
    required this.draft,
    required this.onPublish,
  });

  final ListingDraft draft;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('公開内容を確認')),
    body: SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('購入者に表示される内容', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          GarmentPhotos(items: draft.items),
          const SizedBox(height: 16),
          Text(
            '販売価格　${draft.price}円',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: onPublish, child: const Text('デモとして公開')),
        ],
      ),
    ),
  );
}

class GarmentPhotos extends StatelessWidget {
  const GarmentPhotos({super.key, required this.items});

  final List<Garment> items;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final item in items)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.asset(
                      item.asset,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(item.name),
                Text('${item.size}cm${item.needsNameReview ? '・記名を要確認' : ''}'),
              ],
            ),
          ),
        ),
    ],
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
