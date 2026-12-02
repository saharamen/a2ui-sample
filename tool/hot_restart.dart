// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:vm_service/vm_service_io.dart';

Future<void> main() async {
  final sessionFile = File('.dart_tool/flutter_dev_session.json');
  if (!sessionFile.existsSync()) {
    stderr.writeln('No session — run tool/launch_ios.sh');
    exit(1);
  }
  final session = jsonDecode(sessionFile.readAsStringSync()) as Map<String, dynamic>;
  final ws = session['vmServiceWs'] as String? ?? '';
  if (ws.isEmpty) {
    stderr.writeln('vmServiceWs missing');
    exit(1);
  }

  final service = await vmServiceConnectUri(ws);
  try {
    final vm = await service.getVM();
    final isolateId = vm.isolates
        ?.cast<dynamic>()
        .where((i) => i.isSystemIsolate != true)
        .map((i) => i.id as String?)
        .firstWhere((id) => id != null, orElse: () => vm.isolates?.first.id);
    if (isolateId == null) {
      stderr.writeln('No isolate');
      exit(1);
    }
    final response = await service.callServiceExtension(
      'ext.flutter.hotRestart',
      isolateId: isolateId,
    );
    if (response.json?['type'] == 'RpcError') {
      stderr.writeln('hotRestart failed: ${response.json}');
      exit(1);
    }
    stdout.writeln('Hot restart OK');
  } finally {
    await service.dispose();
  }
}