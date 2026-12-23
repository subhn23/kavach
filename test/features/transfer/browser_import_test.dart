import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/transfer/browser_import.dart';

void main() {
  test('every guide has an id, label and steps', () {
    for (final g in BrowserGuide.all) {
      expect(g.id, isNotEmpty);
      expect(g.label, isNotEmpty);
      expect(g.steps, isNotEmpty);
    }
    expect(BrowserGuide.byId('edge')?.label, 'Microsoft Edge');
    expect(BrowserGuide.byId('nope'), isNull);
  });

  test('only Chromium browsers can be read directly', () {
    expect(BrowserGuide.byId('edge')!.canReadDirectly, isTrue);
    expect(BrowserGuide.byId('chrome')!.canReadDirectly, isTrue);
    expect(BrowserGuide.byId('brave')!.canReadDirectly, isTrue);
    expect(BrowserGuide.byId('firefox')!.canReadDirectly, isFalse);
    expect(BrowserGuide.byId('safari')!.canReadDirectly, isFalse);
  });

  test('recognises browser CSV headers', () {
    expect(
      BrowserGuide.sourceLabel(['name', 'url', 'username', 'password', 'note']),
      'a Chrome, Edge or Brave export',
    );
    expect(
      BrowserGuide.sourceLabel([
        'url',
        'username',
        'password',
        'httpRealm',
        'formActionOrigin',
        'guid',
      ]),
      'a Firefox export',
    );
    expect(
      BrowserGuide.sourceLabel([
        'Title',
        'URL',
        'Username',
        'Password',
        'Notes',
        'OTPAuth',
      ]),
      'a Safari export',
    );
    expect(BrowserGuide.sourceLabel(['foo', 'bar']), isNull);
  });
}
