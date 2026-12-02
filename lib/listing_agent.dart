import 'package:a2ui_core/a2ui_core.dart';

typedef Json = Map<String, Object?>;

const listingSurface = 'handover';
const confirmHandoverEvent = 'confirm_handover';

/// デモ用の譲渡品（棚1点）。写真はプレースホルダー画像です。
enum TransferItem {
  shelf('item_shelf', '木製の棚', 'assets/shelf.jpg');

  const TransferItem(this.id, this.name, this.asset);
  final String id;
  final String name;
  final String asset;
}

enum HandoverScenario {
  bicycle('自転車で運べるかな', '自転車での搬入条件を整理しました。'),
  disassembly('分解して運びたい', '分解の可否を確認しました。');

  const HandoverScenario(this.label, this.status);
  final String label;
  final String status;
}

class HandoverDraft {
  HandoverDraft({
    required this.item,
    required this.canDisassemble,
    required this.longestPartCm,
    required this.handoverMethod,
  });

  final TransferItem item;
  final bool canDisassemble;
  final int longestPartCm;
  final String handoverMethod;

  factory HandoverDraft.initial() => HandoverDraft(
    item: TransferItem.shelf,
    canDisassemble: false,
    longestPartCm: 0,
    handoverMethod: '未確認（下の欄で相談してください）',
  );

  String get disassembleLabel => canDisassemble ? '可' : '未確認';
  String get longestPartLabel =>
      longestPartCm > 0 ? '${longestPartCm}cm' : '未確認';
}

Json _message(String type, Json payload) => {
  'version': '1.0',
  type: {'surfaceId': listingSurface, ...payload},
};

Json _path(String path) => {'@path': path};

List<Json> handoverProposal(
  HandoverScenario scenario, {
  required bool canDisassemble,
  required int longestPartCm,
  required String handoverMethod,
}) {
  const item = TransferItem.shelf;
  final disassembleText = canDisassemble ? '可（ボルト留め）' : '不可';
  final longestText = '${longestPartCm}cm（棚板）';
  final bicycle = scenario == HandoverScenario.bicycle;
  return [
    _message('createSurface', {'catalogId': BasicCatalog.v1_0Id}),
    _message('updateComponents', {
      'components': [
        {
          'id': 'root',
          'component': 'Column',
          'children': [
            if (bicycle) 'longest',
            'disassemble',
            if (!bicycle) 'longest',
            'handover',
            if (bicycle) 'transport_note',
            'status',
            'apply',
          ],
        },
        {
          'id': 'status',
          'component': 'Text',
          'variant': 'caption',
          'text': _path('/status'),
        },
        {
          'id': 'disassemble',
          'component': 'Text',
          'text': _path('/disassemble'),
        },
        {'id': 'longest', 'component': 'Text', 'text': _path('/longest_cm')},
        {'id': 'handover', 'component': 'Text', 'text': _path('/handover')},
        if (bicycle)
          {
            'id': 'transport_note',
            'component': 'Text',
            'text': '運ぶ前に、荷台に収まるかと固定方法を確認してください。',
          },
        {
          'id': 'apply',
          'component': 'Button',
          'child': 'apply_label',
          'variant': 'primary',
          'action': {
            'event': {
              'name': confirmHandoverEvent,
              'context': {
                item.id: true,
                'can_disassemble': _path('/can_disassemble'),
                'longest_cm': _path('/longest_cm_value'),
                'handover_method': _path('/handover_method'),
              },
            },
          },
        },
        {'id': 'apply_label', 'component': 'Text', 'text': '受け渡し内容を確認'},
      ],
    }),
    _message('updateDataModel', {
      'value': {
        'status': scenario.status,
        'disassemble': '分解の可否：$disassembleText',
        'longest_cm': '一番長い部材：$longestText',
        'handover': '受け渡し方法：$handoverMethod',
        'handover_method': handoverMethod,
        'can_disassemble': canDisassemble,
        'longest_cm_value': longestPartCm,
        'selected': {item.id: true},
      },
    }),
  ];
}

Json handoverStatus(String status) =>
    _message('updateDataModel', {'path': '/status', 'value': status});

class ParsedAssistantPlan {
  const ParsedAssistantPlan({
    required this.request,
    required this.canDisassemble,
    required this.longestPartCm,
    required this.handoverMethod,
  });

  final HandoverScenario request;
  final bool canDisassemble;
  final int longestPartCm;
  final String handoverMethod;
}

ParsedAssistantPlan? parseAssistantPlan(String text) {
  final query = text.trim();
  if (query.isEmpty) return null;

  final scenario = matchHandoverScenario(query);
  if (scenario == null) return null;

  return switch (scenario) {
    HandoverScenario.bicycle => const ParsedAssistantPlan(
      request: HandoverScenario.bicycle,
      canDisassemble: true,
      longestPartCm: 120,
      handoverMethod: '自転車後部に分解して積載（近所で受け渡し）',
    ),
    HandoverScenario.disassembly => const ParsedAssistantPlan(
      request: HandoverScenario.disassembly,
      canDisassemble: true,
      longestPartCm: 120,
      handoverMethod: '分解して玄関前で受け渡し',
    ),
  };
}

HandoverScenario? matchHandoverScenario(String text) {
  final query = text.trim();
  if (query.isEmpty) return null;
  for (final scenario in HandoverScenario.values) {
    if (query == scenario.label) return scenario;
  }
  if (query.contains('自転車') || query.contains('運べ') || query.contains('搬入')) {
    return HandoverScenario.bicycle;
  }
  if (query.contains('分解')) return HandoverScenario.disassembly;
  return null;
}

Json deleteListingSurface() => _message('deleteSurface', {});

Json unknownComponent() => _message('updateComponents', {
  'components': [
    {'id': 'status', 'component': 'UnregisteredWidget'},
  ],
});
