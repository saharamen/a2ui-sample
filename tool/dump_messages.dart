import 'dart:convert';
import 'dart:io';

import 'package:a2ui_sample/listing_agent.dart';

void main() {
  const plan = ParsedAssistantPlan(
    request: HandoverScenario.bicycle,
    canDisassemble: true,
    longestPartCm: 120,
    handoverMethod: '自転車後部に分解して積載（近所で受け渡し）',
  );
  stdout.writeln(
    jsonEncode({
      'valid': [
        ...handoverProposal(
          plan.request,
          canDisassemble: plan.canDisassemble,
          longestPartCm: plan.longestPartCm,
          handoverMethod: plan.handoverMethod,
        ),
        deleteListingSurface(),
        handoverStatus('受け渡し合意済み'),
      ],
      'invalid': [unknownComponent()],
    }),
  );
}