import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/autofill/autofill_cubit.dart';
import 'package:kavach/features/autofill/autofill_platform.dart';
import 'package:kavach/features/autofill/domain/autofill_request.dart';
import 'package:kavach/features/autofill/view/autofill_screen.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

class FakeAutofill implements AutofillPlatform {
  AutofillRequest? request;
  final completed = <(String, String)>[];
  int cancelled = 0;
  final _notes = StreamController<void>.broadcast();
  @override
  bool get isSupported => true;
  @override
  Stream<void> get notifications => _notes.stream;
  @override
  Future<AutofillRequest?> pending() async => request;
  @override
  Future<void> complete({String username = '', String password = ''}) async {
    completed.add((username, password));
    request = null;
  }

  @override
  Future<void> cancel() async {
    cancelled++;
    request = null;
  }

  bool enabled = false;
  int opened = 0;
  bool? chromeOff;
  int chromeOpened = 0;
  @override
  Future<bool?> chromeNeedsSetup() async => chromeOff;
  @override
  Future<void> openChromeSettings() async => chromeOpened++;
  @override
  Future<bool> isEnabled() async => enabled;
  @override
  Future<void> openSettings() async => opened++;
}

const cert = 'c0ffee';
AutofillRequest fillApp(String pkg, {String? label}) => AutofillRequest(
  mode: AutofillMode.fill,
  packageName: pkg,
  certSha256: cert,
  appLabel: label,
);
AutofillRequest fillWeb(String domain) => AutofillRequest(
  mode: AutofillMode.fill,
  packageName: 'com.android.chrome',
  certSha256: 'x',
  webDomain: domain,
);
AutofillRequest save({
  String pkg = 'com.android.chrome',
  String? web = 'github.com',
  String user = 'ann',
  String pw = 'new-secret-1',
}) => AutofillRequest(
  mode: AutofillMode.save,
  packageName: pkg,
  certSha256: cert,
  webDomain: web,
  username: user,
  password: pw,
);

Future<(Harness, FakeAutofill)> open(
  WidgetTester t,
  AutofillRequest r,
  List<VaultEntry> entries,
) async {
  final h = await Harness.create(entries: entries);
  final fake = FakeAutofill()..request = r;
  final cubit = AutofillCubit(fake);
  addTearDown(cubit.close);
  await t.runAsync(cubit.refresh);
  await h.pump(
    t,
    BlocProvider.value(
      value: cubit,
      child: AutofillScreen(request: r),
    ),
    size: const Size(390, 844),
  );
  return (h, fake);
}

void main() {
  setUpAll(loadKavachFonts);

  group('fill', () {
    testWidgets('lists matching logins for the site and fills the chosen one', (
      t,
    ) async {
      final (_, fake) = await open(t, fillWeb('github.com'), [
        entry(
          '1',
          'GitHub',
          username: 'ann',
          password: 'gh-pass',
          url: 'https://github.com',
        ),
        entry(
          '2',
          'GitHub work',
          username: 'ann@corp',
          password: 'gh-work',
          url: 'github.com',
        ),
        entry(
          '3',
          'AWS',
          username: 'root',
          password: 'aws-pass',
          url: 'aws.amazon.com',
        ),
      ]);
      expect(find.text('Fill into github.com'), findsOneWidget);
      expect(find.byKey(const Key('af-match-1')), findsOneWidget);
      expect(find.byKey(const Key('af-match-2')), findsOneWidget);
      expect(find.byKey(const Key('af-match-3')), findsNothing);
      await tapKey(t, 'af-match-2');
      await settle(t, rounds: 2);
      expect(fake.completed, [('ann@corp', 'gh-work')]);
    });

    testWidgets('never shows passwords on the picker', (t) async {
      await open(t, fillWeb('github.com'), [
        entry('1', 'GitHub', password: 'gh-pass', url: 'github.com'),
      ]);
      expect(find.textContaining('gh-pass'), findsNothing);
    });

    testWidgets(
      'another entry can be used after confirming, and is remembered for that app',
      (t) async {
        final (h, fake) = await open(
          t,
          fillApp('com.github.android', label: 'GitHub'),
          [entry('1', 'GitHub', username: 'ann', password: 'gh-pass')],
        );
        expect(find.byKey(const Key('af-no-match')), findsOneWidget);
        await typeInto(t, 'af-search', 'git');
        await tapKey(t, 'af-entry-1');
        await t.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('com.github.android'), findsWidgets);
        await t.tap(find.byKey(const Key('af-link-confirm')));
        await settle(t);
        expect(fake.completed, [('ann', 'gh-pass')]);
        expect(h.services.repository.entries.single.autofillTargets, [
          'android:com.github.android:$cert',
        ]);
      },
    );

    testWidgets('declining the link fills nothing', (t) async {
      final (_, fake) = await open(t, fillApp('com.unknown'), [
        entry('1', 'GitHub', username: 'ann', password: 'p'),
      ]);
      await typeInto(t, 'af-search', 'git');
      await tapKey(t, 'af-entry-1');
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Cancel').last);
      await t.pump(const Duration(milliseconds: 300));
      expect(fake.completed, isEmpty);
      expect(fake.cancelled, 0);
    });

    testWidgets('cancel returns nothing', (t) async {
      final (_, fake) = await open(t, fillWeb('github.com'), []);
      await tapKey(t, 'af-cancel');
      await t.pump();
      expect(fake.cancelled, 1);
    });
  });

  group('save', () {
    testWidgets('a new login is saved with the site and remembered', (t) async {
      final (h, fake) = await open(t, save(), []);
      expect(find.text('Save login for github.com?'), findsOneWidget);
      final title = t.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('af-title')),
          matching: find.byType(EditableText),
        ),
      );
      expect(title.controller.text, 'github.com');
      expect(find.textContaining('new-secret-1'), findsNothing);
      await tapKey(t, 'af-save');
      await settle(t);
      final e = h.services.repository.entries.single;
      expect(e.username, 'ann');
      expect(e.password, 'new-secret-1');
      expect(e.url, 'https://github.com');
      expect(e.autofillTargets, ['web:github.com']);
      expect(fake.completed, hasLength(1));
    });

    testWidgets('an app login uses the app name as title and pins the app', (
      t,
    ) async {
      final (h, _) = await open(
        t,
        save(pkg: 'com.bank', web: null).copyWithLabel('My Bank'),
        [],
      );
      await tapKey(t, 'af-save');
      await settle(t);
      final e = h.services.repository.entries.single;
      expect(e.title, 'My Bank');
      expect(e.autofillTargets, ['android:com.bank:$cert']);
    });

    testWidgets(
      'a changed password for a known login offers an update that resets expiry',
      (t) async {
        final (h, fake) = await open(t, save(pw: 'rotated-pass-2'), [
          entry(
            '1',
            'GitHub',
            username: 'ann',
            password: 'old-pass',
            url: 'github.com',
            rotationDays: 90,
            expiresAt: fixedNow,
          ),
        ]);
        expect(find.text('Update password for GitHub?'), findsOneWidget);
        await tapKey(t, 'af-update');
        await settle(t);
        final e = h.services.repository.entries.single;
        expect(e.password, 'rotated-pass-2');
        expect(e.expiresAt, fixedNow.add(const Duration(days: 90)));
        expect(e.autofillTargets, ['web:github.com']);
        expect(fake.completed, hasLength(1));
      },
    );

    testWidgets('the same password again needs no save', (t) async {
      final (h, fake) = await open(t, save(pw: 'same-pass'), [
        entry(
          '1',
          'GitHub',
          username: 'ann',
          password: 'same-pass',
          url: 'github.com',
        ),
      ]);
      expect(find.byKey(const Key('af-already')), findsOneWidget);
      await tapKey(t, 'af-cancel');
      await t.pump();
      expect(fake.cancelled, 1);
      expect(h.services.repository.entries, hasLength(1));
    });

    testWidgets('it can still be saved as a separate entry', (t) async {
      final (h, _) = await open(t, save(pw: 'other-pass'), [
        entry(
          '1',
          'GitHub',
          username: 'ann',
          password: 'old-pass',
          url: 'github.com',
        ),
      ]);
      await tapKey(t, 'af-save-new');
      await t.pump(const Duration(milliseconds: 300));
      await tapKey(t, 'af-save');
      await settle(t);
      expect(h.services.repository.entries, hasLength(2));
    });

    testWidgets('"Not now" saves nothing', (t) async {
      final (h, fake) = await open(t, save(), []);
      await tapKey(t, 'af-cancel');
      await t.pump();
      expect(fake.cancelled, 1);
      expect(h.services.repository.entries, isEmpty);
    });
  });
}

extension on AutofillRequest {
  AutofillRequest copyWithLabel(String label) => AutofillRequest(
    mode: mode,
    packageName: packageName,
    certSha256: certSha256,
    webDomain: webDomain,
    appLabel: label,
    username: username,
    password: password,
  );
}
