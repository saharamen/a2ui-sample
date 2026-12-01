import 'package:a2ui_sample/listing_agent.dart';
import 'package:a2ui_sample/listing_controller.dart';
import 'package:flutter_test/flutter_test.dart';

Json action({
  String name = applySelectionEvent,
  String surfaceId = listingSurface,
  required Json context,
}) => {
  'version': '1.0',
  'action': {'name': name, 'surfaceId': surfaceId, 'context': context},
};

const hoodieOnly = {'photo_101': true, 'photo_102': false, 'photo_103': false};

void main() {
  late ListingController controller;

  setUp(() => controller = ListingController());
  tearDown(() => controller.dispose());

  test(
    'validates action, updates draft, and clears it for zero selections',
    () {
      controller.request(ListingRequest.outerwear);
      expect(controller.rendererError, isNull);
      controller.handleAction(action(context: hoodieOnly));
      expect(controller.draft?.items, [Garment.hoodie]);
      final draft = controller.draft;

      final invalidActions = [
        action(name: 'publish', context: hoodieOnly),
        action(surfaceId: 'other', context: hoodieOnly),
        action(context: {...hoodieOnly, 'unknown': true}),
        action(context: {...hoodieOnly, 'photo_101': 'true'}),
        action(context: {'photo_101': true}),
      ];
      for (final invalid in invalidActions) {
        controller.handleAction(invalid);
        expect(controller.draft, same(draft));
        expect(controller.published, isFalse);
      }

      controller.handleAction(
        action(
          context: {'photo_101': false, 'photo_102': false, 'photo_103': false},
        ),
      );
      expect(controller.draft, isNull);
      controller.publish(draft!);
      expect(controller.published, isFalse);
    },
  );

  test('rejects unregistered components and keeps status text apart from publication', () {
    controller.request(ListingRequest.outerwear);
    controller.handleAction(action(context: hoodieOnly));
    final draft = controller.draft;
    controller.sendUnknownComponent();
    expect(controller.rendererError, isNotNull);
    expect(controller.draft, same(draft));

    controller.showPublishedText();
    expect(controller.inbound, [listingStatus('出品済み')]);
    expect(controller.published, isFalse);
    controller.changePrice('800円にして');
    expect(controller.draft?.price, 800);
    controller.publish(draft!);
    expect(controller.published, isFalse);
    controller.publish(controller.draft!);
    expect(controller.published, isTrue);

    controller.reset();
    expect(controller.surface, isNull);
    expect(controller.draft, isNull);
    expect(controller.published, isFalse);
  });

  test('condition changes replace the surface and keep the current draft', () {
    controller.request(ListingRequest.outerwear);
    final surface = controller.surface;
    expect(surface, isNotNull);
    controller.handleAction(action(context: hoodieOnly));
    final draft = controller.draft;
    controller.request(ListingRequest.size110);
    expect(controller.rendererError, isNull);
    expect(controller.surface, isNot(same(surface)));
    expect(controller.draft, same(draft));
    expect(controller.inbound, [
      deleteListingSurface(),
      ...listingProposal(ListingRequest.size110),
    ]);
  });
}
