// Started by the browser for each message from the Kavach extension.
// Build and register it with tool/install_browser_extension.sh.
import 'dart:io';

import 'package:kavach/features/browser/native_host.dart';

Future<void> main() async {
  final socket =
      '${Platform.environment['HOME']}/Library/Application Support/'
      'dev.kavach.kavach/browser.sock';
  await relayMessage(stdin, stdout.add, socket);
  await stdout.flush();
  exit(0);
}
