// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

Future<void> main() async {
  final sessionFile = File('.dart_tool/flutter_dev_session.json');
  if (!sessionFile.existsSync()) {
    stderr.writeln('No .dart_tool/flutter_dev_session.json — run tool/launch_ios.sh');
    exit(1);
  }

  final session = jsonDecode(sessionFile.readAsStringSync()) as Map<String, dynamic>;
  final ws = session['vmServiceWs'] as String? ?? '';
  if (ws.isEmpty) {
    stderr.writeln('vmServiceWs missing — rerun tool/launch_ios.sh');
    exit(1);
  }

  VmService? service;
  try {
    service = await vmServiceConnectUri(ws);
    final vm = await service.getVM();
    final isolates = vm.isolates ?? [];
    if (isolates.isEmpty) {
      stderr.writeln('No isolates');
      exit(1);
    }
    final isolate = isolates.firstWhere(
      (i) => i.isSystemIsolate != true,
      orElse: () => isolates.first,
    );
    final isolateId = isolate.id;
    if (isolateId == null) {
      stderr.writeln('No isolate id');
      exit(1);
    }
    await service.reloadSources(isolateId);
    stdout.writeln('Hot reload OK');
  } finally {
    await service?.dispose();
  }
}