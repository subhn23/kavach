import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/vault/view/vault_page.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('empty vault fits a small phone with the keyboard open', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    t.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(t.view.reset);
    final h = (await t.runAsync(Harness.create))!;
    await t.pumpWidget(
      h.wrap(
        // As the app's scaffold does: the keyboard takes space from the page.
        Builder(
          builder: (context) => Padding(
            padding: MediaQuery.viewInsetsOf(context),
            child: const VaultPage(),
          ),
        ),
      ),
    );
    await settle(t);
    expect(find.byKey(const Key('vault-empty')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
