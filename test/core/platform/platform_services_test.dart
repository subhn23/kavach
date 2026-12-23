import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/platform/auto_lock.dart';
import 'package:kavach/core/platform/clipboard_service.dart';

class FakeClipboard implements ClipboardApi {
  String? text;
  int writes = 0;
  @override
  Future<String?> read() async => text;
  @override
  Future<void> write(String t) async {
    text = t;
    writes++;
  }

  @override
  Future<void> clear() async => text = '';
}

void main() {
  group('AutoLock', () {
    test('locks after the idle timeout', () {
      fakeAsync((fa) {
        var locks = 0;
        final a = AutoLock(
          onLock: () => locks++,
          idle: const Duration(minutes: 5),
        )..start();
        fa.elapse(const Duration(minutes: 4, seconds: 59));
        expect(locks, 0);
        fa.elapse(const Duration(seconds: 2));
        expect(locks, 1);
        a.dispose();
      });
    });

    test('activity restarts the countdown', () {
      fakeAsync((fa) {
        var locks = 0;
        final a = AutoLock(
          onLock: () => locks++,
          idle: const Duration(minutes: 1),
        )..start();
        for (var i = 0; i < 10; i++) {
          fa.elapse(const Duration(seconds: 50));
          a.touch();
        }
        expect(locks, 0);
        fa.elapse(const Duration(minutes: 1, seconds: 1));
        expect(locks, 1);
        a.dispose();
      });
    });

    test('locks only once per idle period and not again until restarted', () {
      fakeAsync((fa) {
        var locks = 0;
        final a = AutoLock(
          onLock: () => locks++,
          idle: const Duration(minutes: 1),
        )..start();
        fa.elapse(const Duration(minutes: 10));
        expect(locks, 1);
        a.touch(); // activity while locked does nothing
        fa.elapse(const Duration(minutes: 10));
        expect(locks, 1);
        a.start();
        fa.elapse(const Duration(minutes: 2));
        expect(locks, 2);
        a.dispose();
      });
    });

    test('zero idle time disables the timer', () {
      fakeAsync((fa) {
        var locks = 0;
        final a = AutoLock(onLock: () => locks++, idle: Duration.zero)..start();
        fa.elapse(const Duration(hours: 5));
        expect(locks, 0);
        a.dispose();
      });
    });

    test('going to the background locks at once when enabled', () {
      var locks = 0;
      final a = AutoLock(
        onLock: () => locks++,
        idle: const Duration(minutes: 5),
        lockOnBackground: true,
      )..start();
      a.backgrounded();
      expect(locks, 1);
      a.dispose();
    });

    test('going to the background does nothing when disabled', () {
      var locks = 0;
      final a = AutoLock(
        onLock: () => locks++,
        idle: const Duration(minutes: 5),
        lockOnBackground: false,
      )..start();
      a.backgrounded();
      expect(locks, 0);
      a.dispose();
    });

    test('settings can change while running', () {
      fakeAsync((fa) {
        var locks = 0;
        final a = AutoLock(
          onLock: () => locks++,
          idle: const Duration(minutes: 30),
        )..start();
        a.configure(idle: const Duration(minutes: 1), lockOnBackground: true);
        fa.elapse(const Duration(minutes: 2));
        expect(locks, 1);
        a.dispose();
      });
    });

    test('dispose cancels the timer', () {
      fakeAsync((fa) {
        var locks = 0;
        AutoLock(onLock: () => locks++, idle: const Duration(minutes: 1))
          ..start()
          ..dispose();
        fa.elapse(const Duration(hours: 1));
        expect(locks, 0);
      });
    });
  });

  group('ClipboardService', () {
    test('copies and clears after the delay if unchanged', () {
      fakeAsync((fa) {
        final c = FakeClipboard();
        final s = ClipboardService(c);
        s.copy('secret', clearAfter: const Duration(seconds: 30));
        fa.flushMicrotasks();
        expect(c.text, 'secret');
        fa.elapse(const Duration(seconds: 29));
        expect(c.text, 'secret');
        fa.elapse(const Duration(seconds: 2));
        fa.flushMicrotasks();
        expect(c.text, '');
      });
    });

    test('does not wipe something the user copied afterwards', () {
      fakeAsync((fa) {
        final c = FakeClipboard();
        final s = ClipboardService(c);
        s.copy('secret', clearAfter: const Duration(seconds: 30));
        fa.flushMicrotasks();
        c.text = 'something else';
        fa.elapse(const Duration(seconds: 31));
        fa.flushMicrotasks();
        expect(c.text, 'something else');
      });
    });

    test('a second copy restarts the timer for the new value', () {
      fakeAsync((fa) {
        final c = FakeClipboard();
        final s = ClipboardService(c);
        s.copy('one', clearAfter: const Duration(seconds: 30));
        fa.elapse(const Duration(seconds: 20));
        s.copy('two', clearAfter: const Duration(seconds: 30));
        fa.elapse(const Duration(seconds: 20));
        fa.flushMicrotasks();
        expect(c.text, 'two');
        fa.elapse(const Duration(seconds: 11));
        fa.flushMicrotasks();
        expect(c.text, '');
      });
    });

    test('null or zero delay never clears', () {
      fakeAsync((fa) {
        final c = FakeClipboard();
        final s = ClipboardService(c);
        s.copy('keep', clearAfter: Duration.zero);
        fa.elapse(const Duration(hours: 1));
        expect(c.text, 'keep');
      });
    });

    test('clearNow wipes our value but not someone else\'s', () async {
      final c = FakeClipboard();
      final s = ClipboardService(c);
      await s.copy('mine', clearAfter: Duration.zero);
      await s.clearNow();
      expect(c.text, '');
      c.text = 'theirs';
      await s.clearNow();
      expect(c.text, 'theirs');
    });
  });
}
