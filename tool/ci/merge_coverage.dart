// Merges the lcov reports of the root app and every workspace package into one
// report with repository-relative paths, and prints a per-package table.
//
//   dart run tool/ci/merge_coverage.dart <out.info> <summary.md> <dir>...
//
// Each <dir> is a package directory (`.` for the root app) that holds a
// `coverage/lcov.info`. The same source file shows up in several reports (the
// root app's tests also execute package code), so hits are summed per line:
// plain concatenation would count every such line twice.
import 'dart:io';

/// Generated code is left out: nobody writes tests for it and it would only
/// dilute the numbers.
final _generated = RegExp(r'(\.g\.dart|\.gen\.dart|\.config\.dart|\.module\.dart|/generated/)');

void main(List<String> args) {
  if (args.length < 3) {
    stderr.writeln('usage: merge_coverage.dart <out.info> <summary.md> <dir>...');
    exit(64);
  }
  // file -> line -> hits
  final hits = <String, Map<int, int>>{};

  for (final dir in args.skip(2)) {
    final report = File('$dir/coverage/lcov.info');
    if (!report.existsSync()) continue;
    final prefix = dir == '.' ? '' : '$dir/';
    Map<int, int>? lines;
    for (final row in report.readAsLinesSync()) {
      if (row.startsWith('SF:')) {
        final path = '$prefix${row.substring(3)}';
        lines = _generated.hasMatch(path) ? null : hits.putIfAbsent(path, () => {});
      } else if (row.startsWith('DA:') && lines != null) {
        final parts = row.substring(3).split(',');
        final line = int.parse(parts[0]);
        lines[line] = (lines[line] ?? 0) + int.parse(parts[1]);
      }
    }
  }

  final out = StringBuffer();
  final found = <String, int>{};
  final covered = <String, int>{};
  for (final path in hits.keys.toList()..sort()) {
    final lines = hits[path]!;
    final hit = lines.values.where((count) => count > 0).length;
    out.writeln('SF:$path');
    for (final line in lines.keys.toList()..sort()) {
      out.writeln('DA:$line,${lines[line]}');
    }
    out
      ..writeln('LF:${lines.length}')
      ..writeln('LH:$hit')
      ..writeln('end_of_record');
    final package = _packageOf(path);
    found[package] = (found[package] ?? 0) + lines.length;
    covered[package] = (covered[package] ?? 0) + hit;
  }
  File(args[0]).writeAsStringSync(out.toString());

  String percent(int hit, int total) => total == 0 ? '0.0' : (100 * hit / total).toStringAsFixed(1);
  final table = StringBuffer()
    ..writeln('| Package | Lines | Covered | % |')
    ..writeln('| --- | ---: | ---: | ---: |');
  var totalFound = 0;
  var totalCovered = 0;
  for (final package in found.keys.toList()..sort()) {
    table.writeln(
      '| $package | ${found[package]} | ${covered[package]} | ${percent(covered[package]!, found[package]!)} |',
    );
    totalFound += found[package]!;
    totalCovered += covered[package]!;
  }
  table.writeln('| **Total** | $totalFound | $totalCovered | ${percent(totalCovered, totalFound)} |');
  File(args[1]).writeAsStringSync(table.toString());
  stdout.write(table);

  // A floor, not a target: COVERAGE_MIN is set a little under the current
  // total, so the gate only fails when coverage drops by a real margin.
  final floor = double.tryParse(Platform.environment['COVERAGE_MIN'] ?? '');
  if (floor != null) {
    final total = totalFound == 0 ? 0.0 : 100 * totalCovered / totalFound;
    if (total < floor) {
      stderr.writeln(
        'Line coverage ${total.toStringAsFixed(1)} % is below the floor of ${floor.toStringAsFixed(1)} % '
        '(COVERAGE_MIN in tool/ci/gate.sh).',
      );
      exitCode = 1;
    }
  }
}

/// `modules/base/util/lib/x.dart` -> `modules/base/util`, `lib/x.dart` -> `(app)`.
String _packageOf(String path) {
  final parts = path.split('/');
  if (parts.length > 2 && parts[0] == 'modules' && parts[1] == 'base') return parts.take(3).join('/');
  if (parts.length > 1 && (parts[0] == 'modules' || parts[0] == 'packages')) return parts.take(2).join('/');
  return '(app)';
}
