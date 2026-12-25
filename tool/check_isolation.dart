// Task 8 · Runs each deliberately failing fixture in its own child
// `flutter test` command and checks that:
//   - the command exits nonzero,
//   - the fixture test failed for its original reason,
//   - a sentinel test in the same command passed with the default view.
//
// Usage, from the package root:
//   dart run tool/check_isolation.dart
// Set FLUTTER_BIN to use a specific flutter executable.
import 'dart:convert';
import 'dart:io';

const _file = 'test_fixtures/isolation/fixtures_test.dart';
const _sentinel = 'sentinel sees the default view';

/// Fixture suite name → text expected in the failure output.
const _checks = <String, String>{
  'throwing-builder': 'fixture-builder-boom',
  'throwing-ready': 'ready-callback-boom',
  'framework-error': 'A RenderFlex overflowed',
  'matcher-failure': 'paragraphTruncated · confirm #1',
  'missing-boundary': 'No onstage TextAuditBoundary found',
  'locale-fallback': 'locale is en, expected de',
  'empty-loading': 'noEligibleParagraphs',
  'stale-exception': 'exceptionTargetClean · fits',
};

class _Run {
  final names = <int, String>{};
  final results = <int, String>{};
  final output = <int, StringBuffer>{};

  void add(Map<String, Object?> event) {
    final type = event['type'];
    if (type == 'testStart') {
      final test = event['test']! as Map<String, Object?>;
      names[test['id']! as int] = test['name']! as String;
    } else if (type == 'error' || type == 'print') {
      final id = event['testID']! as int;
      (output[id] ??= StringBuffer()).writeln(
        type == 'error' ? event['error'] : event['message'],
      );
    } else if (type == 'testDone') {
      results[event['testID']! as int] = event['result']! as String;
    }
  }

  int? idOf(String name) {
    for (final entry in names.entries) {
      if (entry.value == name) return entry.key;
    }
    return null;
  }
}

Future<void> main() async {
  final flutter = Platform.environment['FLUTTER_BIN'] ?? 'flutter';
  var failures = 0;
  for (final MapEntry(key: suite, value: expected) in _checks.entries) {
    final target = '$suite / ${suite == 'locale-fallback' ? 'de' : 'narrow'}';
    final process = await Process.run(
        flutter,
        [
          'test',
          '--reporter',
          'json',
          // Repeated --plain-name filters are ANDed, so use one regex.
          '--name',
          '^(${RegExp.escape(target)}|${RegExp.escape(_sentinel)})\$',
          _file,
        ],
        runInShell: Platform.isWindows);

    final run = _Run();
    for (final line in LineSplitter.split(process.stdout as String)) {
      if (!line.startsWith('{')) continue;
      try {
        final decoded = jsonDecode(line);
        if (decoded is Map<String, Object?>) run.add(decoded);
      } on FormatException {
        continue;
      }
    }

    final targetId = run.idOf(target);
    final sentinelId = run.idOf(_sentinel);
    final problems = <String>[
      if (process.exitCode == 0) 'child command exited 0',
      if (targetId == null) 'fixture test did not run',
      if (targetId != null && run.results[targetId] == 'success')
        'fixture test passed',
      if (targetId != null &&
          !(run.output[targetId]?.toString().contains(expected) ?? false))
        'failure output lacks "$expected"',
      if (sentinelId == null) 'sentinel did not run',
      if (sentinelId != null && run.results[sentinelId] != 'success')
        'sentinel ${run.results[sentinelId]}',
    ];
    final status = problems.isEmpty ? 'ok  ' : 'FAIL';
    stdout.writeln(
      '$status $suite · exit ${process.exitCode} · '
      'fixture ${targetId == null ? '-' : run.results[targetId]} · '
      'sentinel ${sentinelId == null ? '-' : run.results[sentinelId]}'
      '${problems.isEmpty ? '' : ' · ${problems.join('; ')}'}',
    );
    if (problems.isNotEmpty) {
      failures++;
      if (targetId != null) stdout.writeln(run.output[targetId]);
    }
  }
  stdout.writeln(
    failures == 0
        ? 'All ${_checks.length} isolation checks passed.'
        : '$failures of ${_checks.length} isolation checks failed.',
  );
  exitCode = failures == 0 ? 0 : 1;
}
