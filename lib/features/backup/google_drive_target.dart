import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'backup_target.dart';

/// Supplies a Google OAuth access token with the
/// `https://www.googleapis.com/auth/drive.appdata` scope, or null when the
/// user is signed out. Sign-in itself needs OAuth client ids registered for
/// this app (see docs/google-drive.md); it is kept out of this class.
typedef AccessTokenProvider = Future<String?> Function();

/// Stores backups in the app's hidden Drive folder (`appDataFolder`): other
/// apps and the Drive UI cannot see them, and the app cannot see the user's
/// other files. Files are the encrypted vault; Google never gets the key.
class GoogleDriveTarget implements BackupTarget {
  GoogleDriveTarget(this._token, {http.Client? client})
    : _client = client ?? http.Client();

  final AccessTokenProvider _token;
  final http.Client _client;

  static const _api = 'https://www.googleapis.com/drive/v3/files';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3/files';

  @override
  String get label => 'Google Drive';

  Future<Map<String, String>> _auth() async {
    final t = await _token();
    if (t == null || t.isEmpty) throw const BackupAuthRevoked();
    return {'Authorization': 'Bearer $t'};
  }

  Future<http.Response> _send(Future<http.Response> Function() f) async {
    final http.Response r;
    try {
      r = await f();
    } on SocketException {
      throw const BackupOffline();
    } on http.ClientException {
      throw const BackupOffline();
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return r;
    if (r.statusCode == 401) throw const BackupAuthRevoked();
    if (r.statusCode == 403 && r.body.contains('storageQuotaExceeded')) {
      throw const BackupQuotaExceeded();
    }
    if (r.statusCode == 403 && r.body.contains('insufficient')) {
      throw const BackupAuthRevoked();
    }
    throw BackupUnavailable('Google Drive answered ${r.statusCode}.');
  }

  @override
  Future<List<BackupInfo>> list() async {
    final h = await _auth();
    final uri = Uri.parse(_api).replace(
      queryParameters: {
        'spaces': 'appDataFolder',
        'q': "name contains 'kavach-' and trashed = false",
        'fields': 'files(id,name,createdTime,size)',
        'orderBy': 'createdTime desc',
        'pageSize': '100',
      },
    );
    final r = await _send(() => _client.get(uri, headers: h));
    final files = (jsonDecode(r.body) as Map<String, dynamic>)['files'] as List;
    return [
      for (final f in files.cast<Map<String, dynamic>>())
        BackupInfo(
          id: f['id'] as String,
          name: f['name'] as String,
          createdAt:
              BackupNames.parse(f['name'] as String) ??
              DateTime.parse(f['createdTime'] as String),
          size: int.tryParse('${f['size']}') ?? 0,
        ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> upload(String name, Uint8List bytes) async {
    final h = await _auth();
    const boundary = 'kavach-boundary-7f3a';
    final meta = jsonEncode({
      'name': name,
      'parents': ['appDataFolder'],
    });
    final body = BytesBuilder()
      ..add(utf8.encode('--$boundary\r\n'))
      ..add(
        utf8.encode('Content-Type: application/json; charset=UTF-8\r\n\r\n'),
      )
      ..add(utf8.encode('$meta\r\n'))
      ..add(utf8.encode('--$boundary\r\n'))
      ..add(utf8.encode('Content-Type: application/octet-stream\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    await _send(
      () => _client.post(
        Uri.parse('$_upload?uploadType=multipart'),
        headers: {
          ...h,
          'Content-Type': 'multipart/related; boundary=$boundary',
        },
        body: body.takeBytes(),
      ),
    );
  }

  @override
  Future<Uint8List> download(String id) async {
    final h = await _auth();
    final r = await _send(
      () => _client.get(Uri.parse('$_api/$id?alt=media'), headers: h),
    );
    return r.bodyBytes;
  }

  @override
  Future<void> delete(String id) async {
    final h = await _auth();
    await _send(() => _client.delete(Uri.parse('$_api/$id'), headers: h));
  }
}
