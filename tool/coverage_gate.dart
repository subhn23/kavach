// Fails when line coverage under a path prefix is below a threshold.
//   dart run tool/coverage_gate.dart coverage/lcov.info lib/core 90
import 'dart:io';

void main(List<String> args) {
  final file = args.isNotEmpty ? args[0] : 'coverage/lcov.info';
  final prefix = args.length > 1 ? args[1] : 'lib/core';
  final min = args.length > 2 ? double.parse(args[2]) : 90;
  var found = 0, hit = 0;
  String? current;
  for (final line in File(file).readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll('\\', '/');
    } else if (current != null && current.contains(prefix)) {
      if (line.startsWith('LF:')) found += int.parse(line.substring(3));
      if (line.startsWith('LH:')) hit += int.parse(line.substring(3));
    }
  }
  if (found == 0) {
    stderr.writeln('No coverage data for $prefix');
    exit(1);
  }
  final pct = hit * 100 / found;
  stdout.writeln(
    '$prefix: ${pct.toStringAsFixed(1)}% ($hit/$found lines), minimum $min%',
  );
  if (pct < min) exit(1);
}
