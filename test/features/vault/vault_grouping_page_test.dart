import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/vault/view/vault_page.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

Future<void> open(WidgetTester t) async {
  final h = await Harness.create(
    entries: [
      entry('1', 'Mail', username: 'ann', url: 'https://mail.example.com'),
      entry('2', 'Server', username: 'root', url: 'https://vm.example.com'),
      entry('3', 'Other', url: 'https://other.org'),
    ],
  );
  await h.pump(t, const VaultPage(), size: const Size(1280, 1000));
  await settle(t);
}

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('a domain opens and closes, showing its subdomains', (t) async {
    await open(t);
    expect(find.byKey(const Key('domain-example.com')), findsOneWidget);
    expect(find.byKey(const Key('entry-1')), findsNothing);
    expect(find.byKey(const Key('entry-3')), findsOneWidget);
    await tapKey(t, 'domain-example.com');
    expect(find.text('mail.example.com · ann'), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsOneWidget);
    await tapKey(t, 'domain-example.com');
    expect(find.byKey(const Key('entry-2')), findsNothing);
  });

  testWidgets('searching shows matches inside closed domains', (t) async {
    await open(t);
    await typeInto(t, 'vault-search', 'example');
    await settle(t);
    expect(find.byKey(const Key('entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-2')), findsOneWidget);
  });
}
