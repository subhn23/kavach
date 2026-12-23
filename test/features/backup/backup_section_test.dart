import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/settings/view/settings_page.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

void main() {
  setUpAll(loadKavachFonts);
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('kavach_bs'));
  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<Harness> open(WidgetTester t) async {
    final h = (await t.runAsync(
      () => Harness.create(
        entries: [entry('1', 'GitHub', password: 'gh-pass-123456')],
      ),
    ))!;
    await h.pump(t, const SettingsPage(), size: const Size(1100, 2400));
    return h;
  }

  Future<void> real(WidgetTester t, [int rounds = 4]) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('choosing a folder, backing up and listing the version', (
    t,
  ) async {
    final h = await open(t);
    expect(find.text('No backup folder chosen'), findsOneWidget);
    h.files.directory = dir.path;
    await tapKey(t, 'backup-choose');
    await real(t);
    expect(h.settings.state.backupFolder, dir.path);
    expect(find.byKey(const Key('backup-now')), findsOneWidget);

    await tapKey(t, 'backup-now');
    await real(t, 20);
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.kvch'))
        .toList();
    expect(files, hasLength(1));
    expect(
      find.byKey(Key('backup-version-${files.single.uri.pathSegments.last}')),
      findsOneWidget,
    );
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('the automatic schedule is saved', (t) async {
    final h = await open(t);
    h.files.directory = dir.path;
    await tapKey(t, 'backup-choose');
    await real(t);
    await tapKey(t, 'backup-every');
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Daily'));
    await t.pump();
    expect(h.settings.state.backupEveryDays, 1);
  });

  testWidgets('restoring needs that backup\'s password, then locks', (t) async {
    final h = await open(t);
    h.files.directory = dir.path;
    await tapKey(t, 'backup-choose');
    await real(t);
    await tapKey(t, 'backup-now');
    await real(t, 20);
    await t.pump(const Duration(seconds: 3));
    final name = dir.listSync().whereType<File>().single.uri.pathSegments.last;
    await t.runAsync(() => h.services.repository.upsert(entry('2', 'AWS')));

    await tapKey(t, 'backup-restore-$name');
    await t.pump(const Duration(milliseconds: 300));
    await typeInto(t, 'restore-password', 'wrong password here');
    await tapKey(t, 'restore-confirm');
    await real(t, 6);
    expect(
      find.text('That password does not open this backup'),
      findsOneWidget,
    );
    expect(h.services.repository.isUnlocked, isTrue);

    await typeInto(t, 'restore-password', 'correct horse battery staple');
    await tapKey(t, 'restore-confirm');
    await real(t, 6);
    expect(h.services.repository.isUnlocked, isFalse);
    await t.runAsync(
      () => h.services.repository.unlock('correct horse battery staple'),
    );
    expect(h.services.repository.entries.map((e) => e.title), ['GitHub']);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('a folder that disappeared is explained', (t) async {
    final h = await open(t);
    final gone = '${dir.path}/gone';
    await t.runAsync(
      () => h.settings.update((x) => x.copyWith(backupFolder: gone)),
    );
    await real(t, 6);
    expect(find.byKey(const Key('backup-error')), findsOneWidget);
  });
}
