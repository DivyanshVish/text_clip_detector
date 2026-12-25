// Task 7 · Matcher and failure messages (R7.1–R7.4), P5.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/src/reporting/summary.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import '../support/fixtures.dart';

const _case = TextCase(id: 'small-large', size: Size(320, 640), scale: 2);

TextFinding _finding(
  int ordinal, {
  FindingDisposition disposition = FindingDisposition.error,
}) =>
    TextFinding(
      rule: TextRule.paragraphTruncated,
      ordinal: ordinal,
      locator: 'label-$ordinal',
      size: const Size(124, 32),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      disposition: disposition,
      suppressionReason:
          disposition == FindingDisposition.suppressed ? 'Reviewed' : null,
    );

TextAuditReport _report({
  int inspected = 4,
  List<TextFinding> findings = const [],
  List<TextIssue> issues = const [],
}) =>
    TextAuditReport(
      scenario: _case,
      configurationSource: ConfigurationSource.verifiedBoundary,
      inspectedCount: inspected,
      findings: findings,
      issues: issues,
      exceptionOutcomes: const [],
    );

String _failureOf(TextAuditReport report) {
  try {
    expect(report, hasNoTextClipping());
  } on TestFailure catch (failure) {
    return failure.message ?? '';
  }
  fail('expected the matcher to fail');
}

void main() {
  test('clean report matches', () {
    expect(_report(), hasNoTextClipping());
  });

  test('suppressed-only report matches', () {
    final report = _report(
      findings: [_finding(1, disposition: FindingDisposition.suppressed)],
    );
    expect(report.passed, isTrue);
    expect(report, hasNoTextClipping());
  });

  test('P5: incomplete, invalid and mixed reports never pass', () {
    final failing = {
      'empty': _report(
        inspected: 0,
        issues: const [TextIssue(code: TextIssueCode.noEligibleParagraphs)],
      ),
      'zero inspected without issue': _report(inspected: 0),
      'unready': _report(
        issues: const [
          TextIssue(
            code: TextIssueCode.paragraphNotLaidOut,
            ordinal: 2,
            locator: '#2',
          ),
        ],
      ),
      'ambiguous': _report(
        findings: [_finding(1)],
        issues: const [
          TextIssue(
            code: TextIssueCode.exceptionTargetAmbiguous,
            locator: 'card',
          ),
        ],
      ),
      'stale only': _report(
        issues: const [
          TextIssue(code: TextIssueCode.exceptionTargetClean, locator: 'x'),
        ],
      ),
      'mixed': _report(
        findings: [
          _finding(1),
          _finding(2, disposition: FindingDisposition.suppressed),
        ],
      ),
    };
    for (final MapEntry(key: label, value: report) in failing.entries) {
      expect(report.passed, isFalse, reason: label);
      expect(report, isNot(hasNoTextClipping()), reason: label);
    }
  });

  test('failure message snapshot', () {
    final report = _report(
      findings: [
        _finding(1),
        _finding(3, disposition: FindingDisposition.suppressed),
      ],
      issues: const [
        TextIssue(code: TextIssueCode.exceptionTargetAbsent, locator: 'gone'),
      ],
    );
    const expected =
        'small-large · 320×640 · 2× · en · LTR · verified boundary\n'
        '4 paragraphs checked · 1 error · 1 suppressed · 1 issue\n'
        'exceptionTargetAbsent · gone\n'
        '  The exception key matched no paragraph in scope. Remove the stale '
        'exception or restore the key.\n'
        'paragraphTruncated · label-1 #1 · 124×32 · maxLines 1 · ellipsis\n'
        '  Allow wrapping or increase the available width or height. If the '
        'truncation is intentional, add a TextException for this key.\n'
        'Coverage: laid-out onstage paragraphs only. Ancestor clipping, paint '
        'overflow without a truncation signal and custom painting are not '
        'checked.';
    expect(describeReport(report), expected);

    final message = _failureOf(report);
    for (final line in expected.split('\n')) {
      expect(message, contains(line.trim()));
    }
    expect(message, isNot(contains('label-3')));
  });

  test('twelve blocking entries show ten and the remaining count', () {
    final report = _report(
      findings: [for (var i = 1; i <= 11; i++) _finding(i)],
      issues: const [
        TextIssue(code: TextIssueCode.exceptionTargetAbsent, locator: 'gone'),
      ],
    );
    final message = _failureOf(report);
    expect(message, contains('1 issue'));
    expect(message, contains('11 errors'));
    expect(message, contains('exceptionTargetAbsent · gone'));
    for (var i = 1; i <= 9; i++) {
      expect(message, contains('label-$i #$i '));
    }
    expect(message, isNot(contains('label-10 ')));
    expect(message, isNot(contains('label-11 ')));
    expect(
      message,
      contains('… 2 more blocking entries not shown (12 total).'),
    );
  });

  test('non-report values do not match', () {
    expect(42, isNot(hasNoTextClipping()));
    try {
      expect('report', hasNoTextClipping());
    } on TestFailure catch (failure) {
      expect(failure.message, contains('is not a TextAuditReport'));
    }
  });

  testWidgets('inspectText collects all findings and does not assert', (
    tester,
  ) async {
    final report = await pumpAndInspect(
      tester,
      Column(children: [for (var i = 0; i < 12; i++) truncated('t$i')]),
    );
    expect(report.errors, hasLength(12));
    expect(report.passed, isFalse);
  });

  testWidgets('inspectText rejects an invalid scenario', (tester) async {
    await tester.pumpWidget(host(clean('a')));
    expect(
      () => tester.inspectText(
        scenario: const TextCase(id: ' x', size: Size(1, 1)),
      ),
      throwsArgumentError,
    );
    expect(
      () => tester.inspectText(
        scenario: const TextCase(id: 'x', size: Size(1, 1), scale: 0),
      ),
      throwsArgumentError,
    );
  });
}
