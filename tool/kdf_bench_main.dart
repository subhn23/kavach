// Measures standard-cost key derivation on a real device in release mode:
//   flutter run --release -t tool/kdf_bench_main.dart -d <device>
import 'package:flutter/widgets.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const Center(child: Text('Measuring…', textDirection: TextDirection.ltr)),
  );
  final c = VaultCrypto(useIsolate: true);
  final times = <int>[];
  for (var i = 0; i < 3; i++) {
    final sw = Stopwatch()..start();
    final k = await c.deriveKey('correct horse battery staple');
    sw.stop();
    k.destroy();
    times.add(sw.elapsedMilliseconds);
  }
  // ignore: avoid_print
  print('KAVACH_KDF_BENCH ms=${times.join(',')}');
}
