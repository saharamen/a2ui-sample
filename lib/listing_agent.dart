import 'package:a2ui_core/a2ui_core.dart';

typedef Json = Map<String, Object?>;

const listingSurface = 'listing';
const applySelectionEvent = 'apply_listing_selection';

enum ListingRequest {
  outerwear('上着だけ先に売りたい', '上着を先頭に並べました。'),
  size110('110cmの服をまとめたい', '110cmの服を選びました。白いTシャツは記名の有無を確認してください。'),
  withoutName('名前が写る服は外したい', '記名の確認が必要な白いTシャツを外しました。');

  const ListingRequest(this.label, this.status);
  final String label;
  final String status;
}

enum Garment {
  hoodie('photo_101', '青いジップパーカー', 110, 'hoodie'),
  shirt('photo_102', '白いTシャツ', 110, 'shirt'),
  sweatshirt('photo_103', 'オリーブのスウェット', 120, 'sweatshirt');

  const Garment(this.id, this.name, this.size, this.assetName);
  final String id;
  final String name;
  final int size;
  final String assetName;

  String get label => '$name（${size}cm）';
  String get asset => 'assets/$assetName.png';
  bool get needsNameReview => this == shirt;
}

Json _message(String type, Json payload) => {
  'version': '1.0',
  type: {'surfaceId': listingSurface, ...payload},
};

Json _path(String path) => {'@path': path};

List<Json> listingProposal(ListingRequest request) {
  final selected = switch (request) {
    ListingRequest.outerwear => [Garment.hoodie, Garment.sweatshirt],
    ListingRequest.size110 => [Garment.hoodie, Garment.shirt],
    ListingRequest.withoutName => [Garment.hoodie, Garment.sweatshirt],
  };
  final ordered = [
    ...selected,
    ...Garment.values.where((item) => !selected.contains(item)),
  ];
  final showNameReview = request != ListingRequest.outerwear;
  return [
    _message('createSurface', {'catalogId': BasicCatalog.v1_0Id}),
    _message('updateComponents', {
      'components': [
        {
          'id': 'root',
          'component': 'Column',
          'children': [
            'status',
            ...ordered.map((item) => item.id),
            if (showNameReview) 'name_review',
            'apply',
          ],
        },
        {'id': 'status', 'component': 'Text', 'text': _path('/status')},
        for (final item in ordered)
          {
            'id': item.id,
            'component': 'CheckBox',
            'label': item.label,
            'value': _path('/selected/${item.id}'),
          },
        if (showNameReview)
          {
            'id': 'name_review',
            'component': 'Text',
            'text': '白いTシャツを含める場合は、写真に名前が写っていないか確認してください。',
          },
        {
          'id': 'apply',
          'component': 'Button',
          'child': 'apply_label',
          'variant': 'primary',
          'action': {
            'event': {
              'name': applySelectionEvent,
              'context': {
                for (final item in Garment.values)
                  item.id: _path('/selected/${item.id}'),
              },
            },
          },
        },
        {'id': 'apply_label', 'component': 'Text', 'text': 'この内容を出品に反映'},
      ],
    }),
    _message('updateDataModel', {
      'value': {
        'status': request.status,
        'selected': {
          for (final item in Garment.values) item.id: selected.contains(item),
        },
      },
    }),
  ];
}

Json listingStatus(String status) =>
    _message('updateDataModel', {'path': '/status', 'value': status});

Json deleteListingSurface() => _message('deleteSurface', {});

Json unknownComponent() => _message('updateComponents', {
  'components': [
    {'id': 'status', 'component': 'UnregisteredWidget'},
  ],
});
