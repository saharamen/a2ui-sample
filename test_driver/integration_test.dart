import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final directory = Directory(
    Platform.environment['A2UI_SCREENSHOTS'] ?? 'build/screenshots',
  );
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      await directory.create(recursive: true);
      await File('${directory.path}/$name.png').writeAsBytes(bytes);
      return true;
    },
  );
}
