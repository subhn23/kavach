import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/browser/browser_bridge.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

final now = DateTime.utc(2026, 6, 1, 12);

VaultEntry login(String id, String url, {String user = 'ann', String? totp}) =>
    VaultEntry(
      id: id,
      title: id,
      url: url,
      username: user,
      password: 'pw-$id',
      totpUri: totp,
      updatedAt: DateTime.utc(2026),
    );

void main() {
  late VaultRepository repo;
  late BrowserBridge bridge;
  var approve = true;
  final codes = <String>[];
  var changes = 0;

  setUp(() async {
    approve = true;
    codes.clear();
    changes = 0;
    repo = VaultRepository(
      store: InMemoryVaultStore(),
      crypto: VaultCrypto(params: KdfParams.testOnly),
    );
    await repo.create('correct horse battery staple');
    await repo.upsertMany([
      login('gh', 'https://github.com/login'),
      login(
        'otp',
        'https://accounts.example.com',
        totp: 'otpauth://totp/x?secret=JBSWY3DPEHPK3PXP',
      ),
      login('nas', 'http://192.168.1.2:5000'),
    ]);
    var n = 0;
    bridge = BrowserBridge(
      repo: repo,
      approve: (name, code) async {
        codes.add(code);
        return approve;
      },
      onChanged: () => changes++,
      clock: () => now,
      newId: () => 'new${n++}',
    );
  });

  Future<String> pair() async {
    final r = await bridge.handle({
      'type': 'pair',
      'name': 'Chrome',
      'code': '123456',
    });
    return r['token'] as String;
  }

  Future<Map<String, Object?>> ask(
    String token,
    String type,
    String url, [
    Map<String, Object?> more = const {},
  ]) => bridge.handle({'type': type, 'token': token, 'url': url, ...more});

  test('pairing shows the code and needs approval', () async {
    approve = false;
    final no = await bridge.handle({
      'type': 'pair',
      'name': 'Chrome',
      'code': '123456',
    });
    expect(no['error'], 'refused');
    expect(codes, ['123456']);
    approve = true;
    expect(await pair(), hasLength(greaterThan(30)));
  });

  test('the vault keeps only a hash of the token', () async {
    final token = await pair();
    expect('${repo.meta['browsers']}', isNot(contains(token)));
  });

  test('nothing is answered without a paired token', () async {
    await pair();
    for (final type in ['logins', 'secret', 'check', 'save']) {
      final r = await ask('wrong', type, 'https://github.com', {'id': 'gh'});
      expect(r, {'error': 'unpaired'}, reason: type);
    }
  });

  test('a locked vault answers only that it is locked', () async {
    final token = await pair();
    repo.lock();
    expect(await ask(token, 'logins', 'https://github.com'), {
      'error': 'locked',
    });
  });

  test('forgetting browsers ends their access', () async {
    final token = await pair();
    expect(BrowserBridge.pairedIn(repo), ['Chrome']);
    await repo.setMeta(BrowserBridge.metaKey, null);
    expect(await ask(token, 'logins', 'https://github.com'), {
      'error': 'unpaired',
    });
  });

  test('lists logins for the site, without passwords', () async {
    final token = await pair();
    final r = await ask(token, 'logins', 'https://github.com/session');
    expect(r['logins'], [
      {'id': 'gh', 'title': 'gh', 'username': 'ann', 'hasTotp': false},
    ]);
    expect('$r', isNot(contains('pw-gh')));
  });

  test('a password is released only to its own site', () async {
    final token = await pair();
    expect(await ask(token, 'secret', 'https://evil.com', {'id': 'gh'}), {
      'error': 'no-match',
    });
    final r = await ask(token, 'secret', 'https://github.com', {'id': 'gh'});
    expect(r, {'username': 'ann', 'password': 'pw-gh', 'totp': null});
  });

  test('includes the current one-time code', () async {
    final token = await pair();
    final r = await ask(token, 'secret', 'https://example.com', {'id': 'otp'});
    expect(r['totp'], matches(RegExp(r'^\d{6}$')));
  });

  test('plain http is served on the local network only', () async {
    final token = await pair();
    expect(await ask(token, 'logins', 'http://github.com'), {
      'error': 'insecure',
    });
    final r = await ask(token, 'logins', 'http://192.168.1.2:5000/ui');
    expect((r['logins'] as List).single['id'], 'nas');
    for (final url in ['file:///etc/passwd', 'chrome://settings', 'nonsense']) {
      expect(await ask(token, 'logins', url), {'error': 'insecure'});
    }
  });

  test('check tells a new login from a changed or known one', () async {
    final token = await pair();
    Future<Object?> check(String user, String pw) async => (await ask(
      token,
      'check',
      'https://github.com',
      {'username': user, 'password': pw},
    ))['action'];
    expect(await check('ann', 'pw-gh'), 'none');
    expect(await check('ann', 'changed'), 'update');
    expect(await check('bob', 'anything'), 'new');
    expect(await check('bob', ''), 'none');
  });

  test('save adds a new login', () async {
    final token = await pair();
    await ask(token, 'save', 'https://new.site/signup', {
      'username': 'bob',
      'password': 's3cret',
    });
    final e = repo.entries.firstWhere((e) => e.id == 'new0');
    expect(
      (e.title, e.url, e.username, e.password),
      ('new.site', 'https://new.site', 'bob', 's3cret'),
    );
    expect(changes, 1);
  });

  test('save updates the password of the matching username', () async {
    final token = await pair();
    await ask(token, 'save', 'https://github.com', {
      'username': 'ann',
      'password': 'changed',
    });
    expect(repo.entries, hasLength(3));
    expect(repo.entries.firstWhere((e) => e.id == 'gh').password, 'changed');
  });

  test('unknown requests are refused', () async {
    final token = await pair();
    expect(await ask(token, 'export', 'https://github.com'), {
      'error': 'bad-request',
    });
    expect(await bridge.handle({'type': 5}), {'error': 'bad-request'});
  });
}
