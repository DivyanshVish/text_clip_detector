// Deliberately failing fixtures for tool/check_isolation.dart (task 8).
//
// Kept outside test/ so `flutter test` never discovers them. Each run selects
// one failing test plus the sentinel with --name, so each failure runs
// in its own child command.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

const _narrow = TextCase(id: 'narrow', size: Size(320, 640));

Widget _app(TextCase scenario, Widget child, {List<Locale>? supported}) =>
    MaterialApp(
      locale: scenario.locale,
      supportedLocales: supported ?? [scenario.locale],
      home: Scaffold(
        body: TextAuditBoundary(scenario: scenario, child: child),
      ),
    );

void main() {
  testTextCases(
    'throwing-builder',
    cases: const [_narrow],
    build: (_) => throw StateError('fixture-builder-boom'),
  );

  testTextCases(
    'throwing-ready',
    cases: const [_narrow],
    build: (scenario) => _app(scenario, const Text('Ready')),
    ready: (tester, scenario) async => throw StateError('ready-callback-boom'),
  );

  testTextCases(
    'framework-error',
    cases: const [_narrow],
    build: (scenario) => _app(
      scenario,
      const Row(children: [SizedBox(width: 1000, height: 10), Text('Ok')]),
    ),
  );

  testTextCases(
    'matcher-failure',
    cases: const [_narrow],
    build: (scenario) => _app(
      scenario,
      const SizedBox(
        width: 40,
        child: Text(
          'Confirm purchase now',
          key: ValueKey<String>('confirm'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ),
  );

  testTextCases(
    'missing-boundary',
    cases: const [_narrow],
    build: (scenario) => const MaterialApp(home: Text('No boundary')),
  );

  testTextCases(
    'locale-fallback',
    cases: const [
      TextCase(id: 'de', size: Size(320, 640), locale: Locale('de')),
    ],
    build: (scenario) =>
        _app(scenario, const Text('Kauf'), supported: const [Locale('en')]),
  );

  testTextCases(
    'empty-loading',
    cases: const [_narrow],
    build: (scenario) =>
        _app(scenario, const Center(child: CircularProgressIndicator())),
  );

  testTextCases(
    'stale-exception',
    cases: const [_narrow],
    build: (scenario) =>
        _app(scenario, const Text('Fits', key: ValueKey<String>('fits'))),
    exceptions: const [
      TextException(
        caseId: 'narrow',
        target: ValueKey<String>('fits'),
        reason: 'No longer needed',
      ),
    ],
  );

  testWidgets('sentinel sees the default view', (tester) async {
    expect(tester.view.physicalSize, const Size(2400, 1800));
    expect(tester.view.devicePixelRatio, 3.0);
  });
}
