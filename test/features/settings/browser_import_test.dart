import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/settings/view/settings_page.dart';
import 'package:kavach/features/transfer/chromium_import.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

class FakeBrowsers implements BrowserCredentialReader {
  FakeBrowsers({this.detected = const [], this.result, this.error});

  final List<DetectedBrowser> detected;
  final BrowserReadResult? result;
  final BrowserImportException? error;
  int reads = 0;

  @override
  bool get isSupported => true;

  @override
  Future<List<DetectedBrowser>> detect() async => detected;

  @override
  Future<BrowserReadResult> read(String browserId) async {
    reads++;
    if (error != null) throw error!;
    return result ?? const BrowserReadResult([]);
  }
}

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('the From browser button is always shown', (t) async {
    final h = await Harness.create();
    await h.pump(t, const SettingsPage(), size: const Size(1000, 2600));
    expect(find.byKey(const Key('import-browser')), findsOneWidget);
  });

  testWidgets('reads a detected browser directly and imports its logins', (
    t,
  ) async {
    final fake = FakeBrowsers(
      detected: const [
        DetectedBrowser(id: 'edge', label: 'Microsoft Edge', loginCount: 2),
      ],
      result: const BrowserReadResult([
        ImportedLogin(
          url: 'https://github.com/',
          username: 'ann',
          password: 'p1',
        ),
        ImportedLogin(
          url: 'https://gitlab.com/',
          username: 'bob',
          password: 'p2',
        ),
      ]),
    );
    final h = await Harness.create(browsers: fake);
    await h.pump(t, const SettingsPage(), size: const Size(1000, 2600));

    await tapKey(t, 'import-browser');
    await settle(t);
    expect(find.byKey(const Key('browser-direct-edge')), findsOneWidget);

    await tapKey(t, 'browser-direct-edge');
    await settle(t);
    expect(fake.reads, 1);
    expect(find.text('Import 2 entries?'), findsOneWidget);

    await tapKey(t, 'import-confirm');
    await settle(t);
    expect(h.services.repository.entries.length, 2);
    expect(
      h.services.repository.entries.any((e) => e.title == 'github.com'),
      isTrue,
    );
    await t.pump(const Duration(seconds: 5)); // let the toast timer finish
  });

  testWidgets('shows the export guide for a non-Chromium browser', (t) async {
    final h = await Harness.create(browsers: FakeBrowsers());
    await h.pump(t, const SettingsPage(), size: const Size(1000, 2600));
    await tapKey(t, 'import-browser');
    await settle(t);
    await tapKey(t, 'browser-guide-firefox');
    expect(find.textContaining('about:logins'), findsOneWidget);
    expect(find.byKey(const Key('browser-file-firefox')), findsOneWidget);
  });

  testWidgets('a read error is reported, not swallowed', (t) async {
    final fake = FakeBrowsers(
      detected: const [
        DetectedBrowser(id: 'edge', label: 'Microsoft Edge', loginCount: 1),
      ],
      error: const BrowserImportException('Keychain access was denied.'),
    );
    final h = await Harness.create(browsers: fake);
    await h.pump(t, const SettingsPage(), size: const Size(1000, 2600));
    await tapKey(t, 'import-browser');
    await settle(t);
    await tapKey(t, 'browser-direct-edge');
    await settle(t);
    expect(find.byKey(const Key('import-error')), findsOneWidget);
    expect(h.services.repository.entries, isEmpty);
  });
}
