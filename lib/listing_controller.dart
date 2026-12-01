import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:flutter/foundation.dart';

import 'listing_agent.dart';

class ListingDraft {
  ListingDraft(List<Garment> items, {required this.price})
    : items = List.unmodifiable(items);

  final List<Garment> items;
  final int price;
}

class ListingController extends ChangeNotifier {
  ListingController() {
    _processor = MessageProcessor<ComponentImplementation>(
      catalogs: [basicCatalog()],
      validationConfig: ValidationConfig.strict,
      unifiedOutbound: true,
      outboundListener: (message) {
        if (message is ActionMessage) {
          handleAction(message.toJson());
        }
      },
    );
    _processor.model.onSurfaceCreated.subscribe((value) => _surface = value);
    _processor.model.onSurfaceDeleted.subscribe((_) => _surface = null);
  }

  late final MessageProcessor<ComponentImplementation> _processor;
  SurfaceModel<ComponentImplementation>? _surface;
  ListingDraft? _draft;
  bool _published = false;
  List<Json> _inbound = const [];
  Json? _outbound;
  String? _feedback;
  String? _rendererError;

  SurfaceModel<ComponentImplementation>? get surface => _surface;
  ListingDraft? get draft => _draft;
  bool get published => _published;
  List<Json> get inbound => _inbound;
  Json? get outbound => _outbound;
  String? get feedback => _feedback;
  String? get rendererError => _rendererError;

  void request(ListingRequest request) {
    if (_published) return;
    _feedback = null;
    _outbound = null;
    _receive([
      if (_surface != null) deleteListingSurface(),
      ...listingProposal(request),
    ]);
  }

  void handleAction(Json message) {
    _outbound = message;
    final action = message['action'];
    if (_published ||
        _surface == null ||
        message['version'] != '1.0' ||
        action is! Map ||
        action['name'] != applySelectionEvent ||
        action['surfaceId'] != _surface!.id) {
      _rejectAction();
      return;
    }
    final context = action['context'];
    if (context is! Map ||
        context.length != Garment.values.length ||
        Garment.values.any((item) => context[item.id] is! bool)) {
      _rejectAction();
      return;
    }
    final items = Garment.values
        .where((item) => context[item.id] == true)
        .toList();
    _draft = items.isEmpty
        ? null
        : ListingDraft(items, price: _draft?.price ?? items.length * 600);
    _feedback = null;
    _receive([
      listingStatus(
        items.isEmpty ? '出品する服を選んでください。' : '${items.length}点を出品案に入れました。',
      ),
    ]);
  }

  void _rejectAction() {
    _feedback = '候補の操作を処理できませんでした。';
    notifyListeners();
  }

  void changePrice(String text) {
    if (_published) return;
    final draft = _draft;
    final match = RegExp(r'^([0-9]+)\s*円(?:にして)?[。！!]?$')
        .firstMatch(text.trim());
    final amount = int.tryParse(match?.group(1) ?? '');
    if (draft == null) {
      _feedback = '先に出品する服を選んでください。';
    } else if (amount == null || amount < 1 || amount > 999999) {
      _feedback = '「800円にして」のように、1〜999999円で入力してください。';
    } else {
      _draft = ListingDraft(draft.items, price: amount);
      _feedback = '販売価格を$amount円に変更しました。';
    }
    notifyListeners();
  }

  void publish(ListingDraft reviewed) {
    if (_published || !identical(_draft, reviewed)) return;
    _published = true;
    notifyListeners();
  }

  void showPublishedText() {
    if (_surface != null) _receive([listingStatus('出品済み')]);
  }

  void sendUnknownComponent() {
    if (_surface != null) _receive([unknownComponent()]);
  }

  void reset() {
    if (_surface != null) _processor.processMessages(deleteListingSurface());
    _draft = null;
    _published = false;
    _inbound = const [];
    _outbound = null;
    _feedback = null;
    _rendererError = null;
    notifyListeners();
  }

  void _receive(List<Json> messages) {
    _inbound = List.unmodifiable(messages);
    _rendererError = null;
    try {
      _processor.processMessages(messages);
    } on A2uiError catch (error) {
      _rendererError = error.message;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _processor.dispose();
    super.dispose();
  }
}
