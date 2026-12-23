import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/platform/gateways.dart';

/// Desktop: native open/save dialogs. Mobile: the system picker to open, and
/// the share sheet to save (so the file can go to Drive, Files, email…).
class PlatformFiles implements FileGateway {
  bool get _mobile => Platform.isAndroid || Platform.isIOS;

  @override
  Future<({String name, Uint8List bytes})?> pick() async {
    final f = await openFile();
    if (f == null) return null;
    return (name: f.name, bytes: await f.readAsBytes());
  }

  @override
  Future<void> save(String name, Uint8List bytes) async {
    if (_mobile) {
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/$name';
      await XFile.fromData(bytes, name: name).saveTo(path);
      await SharePlus.instance.share(ShareParams(files: [XFile(path)]));
      return;
    }
    final loc = await getSaveLocation(suggestedName: name);
    if (loc == null) return;
    await XFile.fromData(bytes, name: name).saveTo(loc.path);
  }

  @override
  Future<String?> pickDirectory() async {
    if (_mobile) return null;
    return getDirectoryPath(confirmButtonText: 'Use this folder');
  }
}
