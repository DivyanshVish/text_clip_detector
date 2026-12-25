// Task 6 · Reviewed exceptions (R6.1–R6.5), P3 and P4.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/src/harness/register.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import '../support/fixtures.dart';

TextException _rule(String key, {String caseId = 'unit', String? reason}) =>
    TextException(
      caseId: caseId,
      target: ValueKey<String>(key),
      reason: reason ?? 'Reviewed: $key',
    );

void main() {
  group('input validation (ArgumentError)', () {
    final invalid = <String, List<TextException>>{
      'blank reason': [_rule('a', reason: '  ')],
      'empty reason': [_rule('a', reason: '')],
      'blank key': [_rule('   ')],
      'empty key': [_rule('')],
      'blank case id': [_rule('a', caseId: ' ')],
      'unknown case': [_rule('a', caseId: 'other')],
      'duplicate rule': [_rule('a'), _rule('a', reason: 'Different reason')],
    };
    for (final MapEntry(key: label, value: rules) in invalid.entries) {
      testWidgets('inspectText: $label', (tester) async {
        await tester.pumpWidget(host(truncated('a')));
        expect(
          () => tester.inspectText(scenario: declared, exceptions: rules),
          throwsArgumentError,
        );
      });

      test('testTextCases: $label', () {
        final names = <String>[];
        expect(
          () => registerTextCases(
            'Suite',
            cases: const [declared],
            build: (_) => const SizedBox(),
            exceptions: rules,
            register: (name, body) => names.add(name),
          ),
          throwsArgumentError,
        );
        expect(names, isEmpty);
      });
    }

    test('same key for two different cases is allowed', () {
      final names = <String>[];
      registerTextCases(
        'Suite',
        cases: const [
          declared,
          TextCase(id: 'b', size: Size(1, 1)),
        ],
        build: (_) => const SizedBox(),
        exceptions: [
          _rule('a'),
          _rule('a', caseId: 'b'),
        ],
        register: (name, body) => names.add(name),
      );
      expect(names, hasLength(2));
    });
  });

  group('resolution table', () {
    testWidgets('unique match suppresses and retains evidence and reason', (
      tester,
    ) async {
      final report = await pumpAndInspect(
        tester,
        Column(children: [truncated('a'), clean('b')]),
        exceptions: [_rule('a', reason: 'Details view shows the full name.')],
      );
      final finding = report.findings.single;
      expect(finding.disposition, FindingDisposition.suppressed);
      expect(finding.suppressionReason, 'Details view shows the full name.');
      expect(finding.locator, 'a');
      expect(finding.size.width, 40);
      expect(report.suppressed, [finding]);
      expect(report.errors, isEmpty);
      expect(report.exceptionOutcomes.single.status, ExceptionStatus.applied);
      expect(report.exceptionOutcomes.single.ordinal, 1);
      expect(report.issues, isEmpty);
      expect(report, hasNoTextClipping());
    });

    testWidgets('no default ellipsis exemption', (tester) async {
      final report = await pumpAndInspect(tester, truncated('a'));
      expect(report.errors, hasLength(1));
      expect(report, isNot(hasNoTextClipping()));
    });

    final table =
        <String, (Widget, List<TextException>, ExceptionStatus, TextIssueCode)>{
      'absent target': (
        truncated('a'),
        [_rule('missing')],
        ExceptionStatus.targetAbsent,
        TextIssueCode.exceptionTargetAbsent,
      ),
      'clean target (stale)': (
        Column(children: [truncated('a'), clean('b')]),
        [_rule('b')],
        ExceptionStatus.targetClean,
        TextIssueCode.exceptionTargetClean,
      ),
      'duplicate keys in tree': (
        Column(children: [truncated('dup'), truncated('dup')]),
        [_rule('dup')],
        ExceptionStatus.targetAmbiguous,
        TextIssueCode.exceptionTargetAmbiguous,
      ),
      'shared parent over two truncated labels': (
        KeyedSubtree(
          key: const ValueKey<String>('card'),
          child: Column(children: [truncated('a'), truncated('b')]),
        ),
        [_rule('card')],
        ExceptionStatus.targetAmbiguous,
        TextIssueCode.exceptionTargetAmbiguous,
      ),
      'shared parent over truncated and clean labels': (
        KeyedSubtree(
          key: const ValueKey<String>('card'),
          child: Column(children: [truncated('a'), clean('b')]),
        ),
        [_rule('card')],
        ExceptionStatus.targetAmbiguous,
        TextIssueCode.exceptionTargetAmbiguous,
      ),
    };
    for (final MapEntry(key: label, value: (tree, rules, status, code))
        in table.entries) {
      testWidgets(label, (tester) async {
        final report = await pumpAndInspect(tester, tree, exceptions: rules);
        expect(report.exceptionOutcomes.single.status, status);
        expect(report.issues.map((i) => i.code), contains(code));
        expect(report.suppressed, isEmpty);
        expect(report.passed, isFalse);
        expect(report, isNot(hasNoTextClipping()));
      });
    }

    testWidgets('overlapping ancestor and label targets', (tester) async {
      final report = await pumpAndInspect(
        tester,
        Column(
          children: [
            KeyedSubtree(
              key: const ValueKey<String>('card'),
              child: truncated('label'),
            ),
            clean('other'),
          ],
        ),
        exceptions: [_rule('card'), _rule('label')],
      );
      expect(report.exceptionOutcomes.map((o) => o.status), [
        ExceptionStatus.overlapping,
        ExceptionStatus.overlapping,
      ]);
      expect(report.issues.map((i) => i.code), [
        TextIssueCode.overlappingExceptions,
        TextIssueCode.overlappingExceptions,
      ]);
      expect(report.errors, hasLength(1));
      expect(report.suppressed, isEmpty);
    });

    testWidgets('a repeated key on one paragraph is collapsed', (tester) async {
      final report = await pumpAndInspect(
        tester,
        KeyedSubtree(
          key: const ValueKey<String>('same'),
          child: truncated('same'),
        ),
        exceptions: [_rule('same')],
      );
      expect(report.exceptionOutcomes.single.status, ExceptionStatus.applied);
      expect(report, hasNoTextClipping());
    });

    testWidgets('a target awaiting layout cannot be applied', (tester) async {
      await tester.pumpWidget(
        host(Column(children: [truncated('a'), clean('b')])),
      );
      tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.byKey(const ValueKey<String>('a')),
              matching: find.byType(RichText),
            ),
          )
          .markNeedsLayout();
      final report = tester.inspectText(
        scenario: declared,
        exceptions: [_rule('a')],
      );
      expect(
        report.exceptionOutcomes.single.status,
        ExceptionStatus.targetNotLaidOut,
      );
      expect(report.passed, isFalse);
      await tester.pump();
    });

    testWidgets('a target outside the scope is absent', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: [
              KeyedSubtree(
                key: const ValueKey<String>('scope'),
                child: truncated('inside'),
              ),
              truncated('outside'),
            ],
          ),
        ),
      );
      final report = tester.inspectText(
        scenario: declared,
        scope: find.byKey(const ValueKey<String>('scope')),
        exceptions: [_rule('inside'), _rule('outside')],
      );
      expect(report.exceptionOutcomes.map((o) => o.status), [
        ExceptionStatus.applied,
        ExceptionStatus.targetAbsent,
      ]);
    });
  });

  group('seeded permutations', () {
    for (var seed = 0; seed < 20; seed++) {
      testWidgets('P3 partition and P4 locality, seed $seed', (tester) async {
        final random = Random(seed);
        final count = 4 + random.nextInt(9);
        final labels = [
          for (var i = 0; i < count; i++) ('l$i', random.nextBool()),
        ]..shuffle(random);
        final truncatedKeys = [
          for (final (key, isTruncated) in labels)
            if (isTruncated) key,
        ];
        final targeted = truncatedKeys.where((_) => random.nextBool()).toList()
          ..shuffle(random);

        Widget tree() => Column(
              children: [
                for (final (key, isTruncated) in labels)
                  isTruncated ? truncated(key) : clean(key),
              ],
            );

        final baseline = await pumpAndInspect(tester, tree());
        final report = tester.inspectText(
          scenario: declared,
          exceptions: [for (final key in targeted) _rule(key)],
        );

        // P3: every finding is either an error or suppressed.
        expect(
          report.errors.length + report.suppressed.length,
          report.findings.length,
        );
        expect(report.findings.length, truncatedKeys.length);
        expect(
          report.suppressed.map((f) => f.locator).toSet(),
          targeted.toSet(),
        );
        expect(report.passed, targeted.length == truncatedKeys.length);

        // P4: only targeted findings change disposition.
        for (var i = 0; i < report.findings.length; i++) {
          final before = baseline.findings[i];
          final after = report.findings[i];
          expect(after.locator, before.locator);
          expect(after.size, before.size);
          if (!targeted.contains(after.locator)) expect(after, before);
        }

        // Exception order does not change the outcome per target.
        final reversed = tester.inspectText(
          scenario: declared,
          exceptions: [for (final key in targeted.reversed) _rule(key)],
        );
        expect(reversed.findings, report.findings);
        expect(
          {for (final o in reversed.exceptionOutcomes) o.target: o.status},
          {for (final o in report.exceptionOutcomes) o.target: o.status},
        );
      });
    }
  });
}
