import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:flutter/foundation.dart';

import 'listing_agent.dart';

class ListingController extends ChangeNotifier {
  ListingController({this.onReview}) {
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

  final ValueChanged<HandoverDraft>? onReview;

  late final MessageProcessor<ComponentImplementation> _processor;
  SurfaceModel<ComponentImplementation>? _surface;
  HandoverDraft? _draft;
  bool _published = false;
  List<Json> _inbound = const [];
  Json? _outbound;
  String? _feedback;
  String? _rendererError;

  SurfaceModel<ComponentImplementation>? get surface => _surface;
  HandoverDraft? get draft => _draft;
  bool get published => _published;
  List<Json> get inbound => _inbound;
  Json? get outbound => _outbound;
  String? get feedback => _feedback;
  String? get rendererError => _rendererError;

  HandoverDraft get initialPreview => HandoverDraft.initial();

  void request(HandoverScenario scenario) {
    if (_published) return;
    _applyAgentPlan(parseAssistantPlan(scenario.label)!);
  }

  void handleAction(Json message) {
    _outbound = message;
    final action = message['action'];
    if (_published ||
        _surface == null ||
        message['version'] != '1.0' ||
        action is! Map ||
        action['name'] != confirmHandoverEvent ||
        action['surfaceId'] != _surface!.id) {
      _rejectAction();
      return;
    }
    final context = action['context'];
    final item = TransferItem.shelf;
    if (context is! Map ||
        context[item.id] != true ||
        context['can_disassemble'] is! bool ||
        context['longest_cm'] is! int ||
        context['handover_method'] is! String ||
        (context['handover_method'] as String).trim().isEmpty) {
      _rejectAction();
      return;
    }
    if (context['longest_cm'] as int < 1) {
      _rejectAction();
      return;
    }
    final draft = HandoverDraft(
      item: item,
      canDisassemble: context['can_disassemble'] as bool,
      longestPartCm: context['longest_cm'] as int,
      handoverMethod: context['handover_method'] as String,
    );
    _draft = draft;
    _feedback = null;
    notifyListeners();
    onReview?.call(draft);
  }

  void _rejectAction() {
    _feedback = '受け渡しの操作を処理できませんでした。';
    notifyListeners();
  }

  bool submitAssistantPrompt(String text) {
    if (_published) return false;
    final query = text.trim();
    if (query.isEmpty) return false;

    final plan = parseAssistantPlan(query);
    if (plan == null) {
      _feedback = '例:「自転車で運べるかな」「分解して運びたい」';
      notifyListeners();
      return false;
    }

    _applyAgentPlan(plan);
    return _rendererError == null;
  }

  void _applyAgentPlan(ParsedAssistantPlan plan) {
    _feedback = null;
    _outbound = null;
    _receive([
      if (_surface != null) deleteListingSurface(),
      ...handoverProposal(
        plan.request,
        canDisassemble: plan.canDisassemble,
        longestPartCm: plan.longestPartCm,
        handoverMethod: plan.handoverMethod,
      ),
    ]);
  }

  void publish(HandoverDraft reviewed) {
    if (_published || !identical(_draft, reviewed)) return;
    _published = true;
    notifyListeners();
  }

  void showPublishedText() {
    final message = handoverStatus('受け渡し合意済み');
    if (_surface != null) _receive([message], append: true);
  }

  void sendUnknownComponent() {
    if (_surface == null) {
      _rendererError = '先にアシスタントへ質問してください。';
      notifyListeners();
      return;
    }
    _receive([unknownComponent()], append: true);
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

  void _receive(List<Json> messages, {bool append = false}) {
    _inbound = List.unmodifiable([if (append) ..._inbound, ...messages]);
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
