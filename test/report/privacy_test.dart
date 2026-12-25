// Task 5 · Privacy-safe immutable reports (R5.1–R5.5), P1 and P8.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/src/reporting/summary.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import '../support/fixtures.dart';

const _sentinel = 'SENTINEL-7f3a9 user@example.com\nIBAN DE00 1234';
const _unsafeKey = 'unsafe key SENTINEL-KEY with spaces';

Widget _tree() => Column(
      children: [
        // Unkeyed truncating label containing secrets.
        SizedBox(
          width: 40,
          child: Text(
            '$_sentinel ${'long ' * 200}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // Unsafe key: must fall back to the ordinal.
        SizedBox(
          width: 40,
          child: Text(
            _sentinel,
            key: const ValueKey<String>(_unsafeKey),
            maxLines: 2,
          ),
        ),
        // Safe key nested under an unsafe one.
        KeyedSubtree(
          key: const ValueKey<String>(_unsafeKey),
          child: truncated('safe-key', text: _sentinel),
        ),
        // Clean multiline secret.
        const Text(_sentinel),
        // Editable value never becomes a paragraph.
        SizedBox(
          width: 200,
          child: TextField(
            controller: TextEditingController(text: 'TYPED-SENTINEL-55'),
          ),
        ),
      ],
    );

Future<TextAuditReport> _pumpTree(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Material(
        child: Align(alignment: Alignment.topLeft, child: _tree()),
      ),
    ),
  );
  return tester.inspectText(scenario: declared);
}

String _everything(TextAuditReport report) => [
      report.toString(),
      describeReport(report),
      for (final f in report.findings) f.toString(),
      for (final i in report.issues) i.toString(),
      for (final o in report.exceptionOutcomes) o.toString(),
      for (final f in report.findings) f.locator,
      for (final i in report.issues) '${i.locator}',
    ].join('\n');

String _mismatch(TextAuditReport report) {
  try {
    expect(report, hasNoTextClipping());
  } on TestFailure catch (failure) {
    return failure.message ?? '';
  }
  fail('expected the matcher to fail');
}

void main() {
  testWidgets('P8: generated diagnostics omit paragraph and editable text', (
    tester,
  ) async {
    final report = await _pumpTree(tester);
    expect(report.errors, hasLength(3));
    final output = '${_everything(report)}\n${_mismatch(report)}';
    for (final secret in [
      'SENTINEL-7f3a9',
      'user@example.com',
      'IBAN',
      'SENTINEL-KEY',
      'TYPED-SENTINEL-55',
      'long long',
      'Instance of',
      'RichText',
      'RenderParagraph',
    ]) {
      expect(output, isNot(contains(secret)), reason: secret);
    }
    expect(report.findings.map((f) => f.locator), ['#1', '#2', 'safe-key']);
  });

  testWidgets('summary size is bounded regardless of label length', (
    tester,
  ) async {
    final short = await pumpAndInspect(tester, truncated('k', text: 'abc' * 5));
    final long = await pumpAndInspect(
      tester,
      truncated('k', text: 'abc' * 5000),
    );
    expect(describeReport(long), describeReport(short));
  });

  testWidgets('unsafe exception targets are not printed', (tester) async {
    final report = await pumpAndInspect(
      tester,
      clean('a'),
      exceptions: const [
        TextException(
          caseId: 'unit',
          target: ValueKey<String>(_unsafeKey),
          reason: 'Stale',
        ),
      ],
    );
    expect(report.issues.single.locator, 'exceptions[0]');
    expect(_mismatch(report), isNot(contains('SENTINEL-KEY')));
  });

  testWidgets('returned collections are immutable snapshots', (tester) async {
    final report = await pumpAndInspect(
      tester,
      Column(children: [truncated('a'), truncated('b')]),
      exceptions: const [
        TextException(
          caseId: 'unit',
          target: ValueKey<String>('a'),
          reason: 'Full name shown in details.',
        ),
      ],
    );
    final finding = report.findings.first;
    const issue = TextIssue(code: TextIssueCode.noEligibleParagraphs);
    final outcome = report.exceptionOutcomes.first;
    expect(() => report.findings.add(finding), throwsUnsupportedError);
    expect(() => report.findings.clear(), throwsUnsupportedError);
    expect(() => report.errors.add(finding), throwsUnsupportedError);
    expect(() => report.suppressed.removeLast(), throwsUnsupportedError);
    expect(() => report.issues.add(issue), throwsUnsupportedError);
    expect(() => report.exceptionOutcomes.add(outcome), throwsUnsupportedError);

    final source = [finding];
    final copy = TextAuditReport(
      scenario: declared,
      configurationSource: ConfigurationSource.declared,
      inspectedCount: 1,
      findings: source,
      issues: const [],
      exceptionOutcomes: const [],
    );
    source.clear();
    expect(copy.findings, hasLength(1));
  });

  testWidgets('P1: ten scans of an unchanged tree are equal', (tester) async {
    final first = await _pumpTree(tester);
    for (var i = 0; i < 9; i++) {
      final next = tester.inspectText(scenario: declared);
      expect(next, first);
      expect(next.hashCode, first.hashCode);
      expect(describeReport(next), describeReport(first));
    }
  });

  testWidgets('report contains case metadata and stable rule ids', (
    tester,
  ) async {
    const scenario = TextCase(
      id: 'meta',
      size: Size(320, 640),
      scale: 2,
      locale: Locale('de', 'DE'),
    );
    final report = await pumpAndInspect(
      tester,
      truncated('x'),
      scenario: scenario,
    );
    expect(report.scenario, scenario);
    expect(report.configurationSource, ConfigurationSource.declared);
    expect(report.findings.single.rule.name, 'paragraphTruncated');
    expect(TextIssueCode.values.map((c) => c.name), [
      'noEligibleParagraphs',
      'paragraphNotLaidOut',
      'exceptionTargetAbsent',
      'exceptionTargetAmbiguous',
      'exceptionTargetClean',
      'exceptionTargetNotLaidOut',
      'overlappingExceptions',
    ]);
    expect(
      describeReport(report).split('\n').first,
      'meta · 320×640 · 2× · de-DE · LTR · declared metadata',
    );
  });
}
