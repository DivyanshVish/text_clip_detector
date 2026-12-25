// Task 4 · Post-layout evidence (R4.1–R4.5).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/src/scan/probe.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import '../support/fixtures.dart';

class _FakeProbe implements ParagraphProbe {
  _FakeProbe({
    this.attached = true,
    this.hasSize = true,
    this.debugNeedsLayout = false,
    this.truncated = false,
  });

  @override
  final bool attached;
  @override
  final bool hasSize;
  @override
  final bool debugNeedsLayout;
  final bool truncated;

  int sizeReads = 0;
  int signalReads = 0;

  bool get _ready => attached && hasSize && !debugNeedsLayout;

  @override
  Size get size {
    sizeReads++;
    if (!_ready) throw StateError('size read before layout');
    return const Size(10, 20);
  }

  @override
  bool get didExceedMaxLines {
    signalReads++;
    if (!_ready) throw StateError('signal read before layout');
    return truncated;
  }

  @override
  TextOverflow get overflow => TextOverflow.ellipsis;

  @override
  int? get maxLines => 1;
}

void main() {
  group('decision function with a fake probe', () {
    final cases = <String, (_FakeProbe, NotLaidOutReason)>{
      'detached': (_FakeProbe(attached: false), NotLaidOutReason.detached),
      'needs layout': (
        _FakeProbe(debugNeedsLayout: true),
        NotLaidOutReason.needsLayout,
      ),
      'no size': (_FakeProbe(hasSize: false), NotLaidOutReason.noSize),
    };
    for (final MapEntry(key: label, value: (probe, reason)) in cases.entries) {
      test('$label → not laid out, no layout reads', () {
        final state = classifyParagraph(probe);
        expect(
          state,
          isA<NotLaidOut>().having((s) => s.reason, 'reason', reason),
        );
        expect(probe.sizeReads, 0);
        expect(probe.signalReads, 0);
      });
    }

    for (final truncated in [true, false]) {
      test('ready, truncated=$truncated → one signal read', () {
        final probe = _FakeProbe(truncated: truncated);
        final state = classifyParagraph(probe);
        expect(
          state,
          isA<Measured>()
              .having((s) => s.truncated, 'truncated', truncated)
              .having((s) => s.size, 'size', const Size(10, 20))
              .having((s) => s.maxLines, 'maxLines', 1),
        );
        expect(probe.signalReads, 1);
        expect(probe.sizeReads, 1);
      });
    }
  });

  group('positive fixtures', () {
    testWidgets('Text with one-line ellipsis', (tester) async {
      final report = await pumpAndInspect(tester, truncated('t'));
      final finding = report.findings.single;
      expect(finding.rule, TextRule.paragraphTruncated);
      expect(finding.locator, 't');
      expect(finding.size.width, 40);
      expect(finding.overflow, TextOverflow.ellipsis);
      expect(finding.maxLines, 1);
      expect(finding.disposition, FindingDisposition.error);
    });

    testWidgets('multiline truncation without ellipsis', (tester) async {
      final report = await pumpAndInspect(
        tester,
        const SizedBox(
          width: 60,
          child: Text(
            'One two three four five six seven eight nine ten',
            key: ValueKey<String>('m'),
            maxLines: 2,
          ),
        ),
      );
      final finding = report.findings.single;
      expect(finding.maxLines, 2);
      expect(finding.overflow, TextOverflow.clip);
    });

    testWidgets('Text.rich reports at paragraph granularity', (tester) async {
      final report = await pumpAndInspect(
        tester,
        const SizedBox(
          width: 40,
          child: Text.rich(
            TextSpan(
              text: 'Return ',
              children: [
                TextSpan(text: '12.5'),
                TextSpan(text: ' % p.a.'),
              ],
            ),
            key: ValueKey<String>('rich'),
            maxLines: 1,
            overflow: TextOverflow.fade,
          ),
        ),
      );
      expect(report.inspectedCount, 1);
      expect(report.findings.single.overflow, TextOverflow.fade);
    });

    testWidgets('RichText', (tester) async {
      final report = await pumpAndInspect(
        tester,
        SizedBox(
          width: 40,
          child: RichText(
            key: const ValueKey<String>('raw'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: const TextSpan(text: 'A long raw paragraph'),
          ),
        ),
      );
      expect(report.findings.single.locator, 'raw');
    });

    testWidgets('truncation inside a scrollable below the fold counts', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: Column(
              children: [
                for (var i = 0; i < 60; i++) Text('Line $i'),
                Align(alignment: Alignment.topLeft, child: truncated('deep')),
              ],
            ),
          ),
        ),
      );
      final report = tester.inspectText(scenario: declared);
      expect(report.inspectedCount, 61);
      expect(report.findings.single.locator, 'deep');
    });
  });

  group('negative fixtures', () {
    testWidgets('Text, Text.rich and RichText that fit', (tester) async {
      final report = await pumpAndInspect(
        tester,
        Column(
          children: [
            const Text('Fits', maxLines: 1, overflow: TextOverflow.ellipsis),
            const Text.rich(
              TextSpan(
                text: 'Also',
                children: [TextSpan(text: ' fits')],
              ),
            ),
            RichText(text: const TextSpan(text: 'Raw fits'), maxLines: 1),
            const SizedBox(
              width: 60,
              child: Text('Wraps onto many lines freely'),
            ),
          ],
        ),
      );
      expect(report.inspectedCount, 4);
      expect(report.findings, isEmpty);
      expect(report.passed, isTrue);
    });

    testWidgets('complete paragraphs below the fold are not flagged', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: Column(
              children: [for (var i = 0; i < 80; i++) Text('Paragraph $i')],
            ),
          ),
        ),
      );
      final report = tester.inspectText(scenario: declared);
      expect(report.inspectedCount, 80);
      expect(report.findings, isEmpty);
    });
  });

  group('documented v0.1 blind spots (unsupported, not detected)', () {
    testWidgets('ancestor-only clip of a complete paragraph', (tester) async {
      final report = await pumpAndInspect(
        tester,
        const ClipRect(
          child: SizedBox(
            width: 20,
            height: 10,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: 400,
              maxHeight: 400,
              child: Text('Complete paragraph'),
            ),
          ),
        ),
      );
      expect(report.inspectedCount, 1);
      expect(report.findings, isEmpty);
    });

    testWidgets('horizontal paint overflow with softWrap false', (
      tester,
    ) async {
      final report = await pumpAndInspect(
        tester,
        const SizedBox(
          width: 40,
          child: Text(
            'A long label that cannot wrap',
            softWrap: false,
            overflow: TextOverflow.clip,
          ),
        ),
      );
      expect(report.findings, isEmpty);
    });

    testWidgets('height-constrained paragraph without maxLines', (
      tester,
    ) async {
      final report = await pumpAndInspect(
        tester,
        const ClipRect(
          child: SizedBox(
            width: 60,
            height: 14,
            child: Text('Several words that wrap onto more lines'),
          ),
        ),
      );
      expect(report.findings, isEmpty);
    });
  });

  testWidgets('a paragraph awaiting layout is incomplete coverage', (
    tester,
  ) async {
    await tester.pumpWidget(host(Column(children: [clean('a'), clean('b')])));
    tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('b')),
            matching: find.byType(RichText),
          ),
        )
        .markNeedsLayout();

    final report = tester.inspectText(scenario: declared);
    expect(report.inspectedCount, 1);
    expect(report.isComplete, isFalse);
    expect(report.issues.single.code, TextIssueCode.paragraphNotLaidOut);
    expect(report.issues.single.locator, 'b');
    expect(report, isNot(hasNoTextClipping()));
    await tester.pump();
  });

  testWidgets('P2: one finding per true signal and none for false', (
    tester,
  ) async {
    final widths = [10.0, 30.0, 60.0, 120.0, 240.0, 480.0];
    await tester.pumpWidget(
      host(
        Column(
          children: [
            for (final w in widths)
              SizedBox(
                width: w,
                child: Text(
                  'Twenty chars label!!',
                  key: ValueKey<String>('w${w.toInt()}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ),
    );
    final signals = [
      for (final w in widths)
        if (tester
            .renderObject<RenderParagraph>(
              find.descendant(
                of: find.byKey(ValueKey<String>('w${w.toInt()}')),
                matching: find.byType(RichText),
              ),
            )
            .didExceedMaxLines)
          'w${w.toInt()}',
    ];
    final report = tester.inspectText(scenario: declared);
    expect(report.findings.map((f) => f.locator), signals);
    // 20 glyphs × 14 px = 280 px in the test font.
    expect(signals, ['w10', 'w30', 'w60', 'w120', 'w240']);
  });
}
