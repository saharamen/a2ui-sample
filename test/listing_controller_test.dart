import 'package:a2ui_sample/listing_agent.dart';
import 'package:a2ui_sample/listing_controller.dart';
import 'package:flutter_test/flutter_test.dart';

Json action({
  String name = confirmHandoverEvent,
  String surfaceId = listingSurface,
  required Json context,
}) => {
  'version': '1.0',
  'action': {'name': name, 'surfaceId': surfaceId, 'context': context},
};

const handoverOk = {
  'item_shelf': true,
  'can_disassemble': true,
  'longest_cm': 120,
  'handover_method': '自転車後部に分解して積載（近所で受け渡し）',
};

void main() {
  late ListingController controller;

  setUp(() => controller = ListingController());
  tearDown(() => controller.dispose());

  test('processes a bicycle prompt into a surface before confirming', () {
    expect(controller.submitAssistantPrompt('自転車で運べるかな'), isTrue);
    expect(controller.surface, isNotNull);
    expect(controller.draft, isNull);
    expect(controller.inbound, hasLength(3));
    expect(controller.rendererError, isNull);
    expect(controller.submitAssistantPrompt('認識できない質問'), isFalse);
    expect(controller.feedback, contains('例:'));
  });

  test('validates confirm action and updates draft', () {
    controller.request(HandoverScenario.bicycle);
    expect(controller.rendererError, isNull);
    controller.handleAction(action(context: handoverOk));
    expect(controller.draft?.longestPartCm, 120);
    expect(controller.draft?.handoverMethod, handoverOk['handover_method']);
    final draft = controller.draft;

    controller.handleAction(action(name: 'publish', context: handoverOk));
    expect(controller.draft, same(draft));

    controller.handleAction(
      action(context: {'item_shelf': true, 'can_disassemble': true}),
    );
    expect(controller.draft, same(draft));

    controller.publish(draft!);
    expect(controller.published, isTrue);
  });

  test('rejects unregistered components and can update status text', () {
    controller.request(HandoverScenario.bicycle);
    controller.handleAction(action(context: handoverOk));
    final draft = controller.draft;
    controller.sendUnknownComponent();
    expect(controller.rendererError, isNotNull);
    expect(controller.draft, same(draft));

    controller.showPublishedText();
    expect(controller.inbound.last, handoverStatus('受け渡し合意済み'));
    expect(controller.published, isFalse);
    controller.reset();
    expect(controller.surface, isNull);
    expect(controller.draft, isNull);
  });

  test('scenario changes replace the surface and keep draft', () {
    controller.request(HandoverScenario.bicycle);
    final surface = controller.surface;
    expect(surface, isNotNull);
    controller.handleAction(action(context: handoverOk));
    final draft = controller.draft;
    controller.request(HandoverScenario.disassembly);
    expect(controller.rendererError, isNull);
    expect(controller.surface, isNot(same(surface)));
    expect(controller.draft, same(draft));
    expect(controller.inbound, [
      deleteListingSurface(),
      ...handoverProposal(
        HandoverScenario.disassembly,
        canDisassemble: true,
        longestPartCm: 120,
        handoverMethod: '分解して玄関前で受け渡し',
      ),
    ]);
  });
}
