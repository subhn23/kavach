import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/password/password_generator.dart';
import 'package:kavach/features/generator/bloc/generator_bloc.dart';
import 'package:kavach/features/generator/view/generator_page.dart';
import 'package:sutra_ui/sutra_ui.dart';

Widget _host() => SuApp(
  brightness: Brightness.dark,
  home: BlocProvider(
    create: (_) =>
        GeneratorBloc(PasswordGenerator(random: Random(7)))
          ..add(const GeneratorEvent.generated()),
    child: const GeneratorPage(),
  ),
);

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1200, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(_host());
  await t.pump(); // let the bloc process the initial event
}

String _password(WidgetTester t) =>
    t.widget<SuSelectableText>(find.byKey(const Key('password'))).data;

void main() {
  testWidgets('shows a generated password and strength label', (t) async {
    await _pump(t);
    expect(_password(t).length, 20);
    expect(find.byKey(const Key('strength')), findsOneWidget);
  });

  testWidgets('regenerate button changes the password', (t) async {
    await _pump(t);
    final before = _password(t);
    await t.tap(find.byKey(const Key('regenerate')));
    await t.pump();
    expect(_password(t), isNot(before));
  });

  testWidgets('toggling symbols off removes symbols', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const Key('toggle-symbols')));
    await t.pump();
    expect(_password(t), matches(RegExp(r'^[a-zA-Z0-9]+$')));
  });

  testWidgets('length slider updates the password length', (t) async {
    await _pump(t);
    t.widget<SuSlider>(find.byKey(const Key('length'))).onChanged(32);
    await t.pump();
    expect(_password(t).length, 32);
    expect(find.text('32'), findsOneWidget);
  });

  testWidgets('dragging the slider changes the length', (t) async {
    await _pump(t);
    final before = _password(t).length;
    await t.drag(find.byKey(const Key('length')), const Offset(150, 0));
    await t.pump();
    expect(_password(t).length, isNot(before));
  });

  testWidgets('keyboard arrows adjust the slider', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const Key('length')));
    await t.pump();
    final before = _password(t).length;
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(_password(t).length, greaterThan(before));
  });

  testWidgets('shows an error when every class is disabled', (t) async {
    await _pump(t);
    for (final k in ['lowercase', 'uppercase', 'digits', 'symbols']) {
      await t.tap(find.byKey(Key('toggle-$k')));
      await t.pump();
    }
    expect(find.byKey(const Key('error')), findsOneWidget);
  });

  testWidgets('copy puts the password on the clipboard', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(t);
    await t.tap(find.byKey(const Key('copy')));
    await t.pump();
    expect(copied, _password(t));
    expect(find.text('Copied'), findsOneWidget);
    await t.pump(const Duration(seconds: 3)); // flush the reset timer
  });

  testWidgets('passphrase mode shows its options and strength', (t) async {
    await _pump(t);
    await t.tap(find.text('Passphrase'));
    await t.pump();
    expect(find.byKey(const Key('words-value')), findsOneWidget);
    expect(find.byKey(const Key('toggle-capitalize')), findsOneWidget);
    expect(find.byKey(const Key('strength')), findsOneWidget);
    expect(_password(t).split('-'), hasLength(5));
    await t.ensureVisible(find.byKey(const Key('toggle-number')));
    await t.tap(find.byKey(const Key('toggle-number')));
    await t.pump();
    expect(RegExp(r'\d').hasMatch(_password(t)), isTrue);
    await t.ensureVisible(find.byKey(const Key('separator-.')));
    await t.tap(find.byKey(const Key('separator-.')));
    await t.pump();
    expect(_password(t).split('.'), hasLength(5));
  });

  testWidgets('history appears after regenerating and can be cleared', (
    t,
  ) async {
    await _pump(t);
    expect(find.byKey(const Key('history')), findsNothing);
    await t.tap(find.byKey(const Key('regenerate')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('history')));
    expect(find.byKey(const Key('history')), findsOneWidget);
    await t.tap(find.byKey(const Key('clear-history')));
    await t.pump();
    expect(find.byKey(const Key('history')), findsNothing);
  });

  testWidgets('Use this password hands the value over', (t) async {
    t.view.physicalSize = const Size(1200, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    String? got;
    await t.pumpWidget(
      SuApp(
        brightness: Brightness.dark,
        home: BlocProvider(
          create: (_) =>
              GeneratorBloc(PasswordGenerator(random: Random(7)))
                ..add(const GeneratorEvent.generated()),
          child: GeneratorPage(onUse: (v) => got = v),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.byKey(const Key('use-password')));
    expect(got, _password(t));
  });
}
