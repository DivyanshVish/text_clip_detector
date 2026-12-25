// Task 3 · Scope and traversal (R3.1–R3.5).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import '../support/fixtures.dart';

void main() {
  testWidgets('root RichText is included when it is the scope', (tester) async {
    final report = await pumpAndInspect(
      tester,
      RichText(
        key: const ValueKey<String>('root'),
        text: const TextSpan(text: 'Root'),
      ),
      scope: find.byKey(const ValueKey<String>('root')),
    );
    expect(report.inspectedCount, 1);
    expect(report.isComplete, isTrue);
  });

  testWidgets('scope root that is itself truncating emits once', (
    tester,
  ) async {
    await tester.pumpWidget(host(truncated('self')));
    final report = tester.inspectText(
      scenario: declared,
      scope: find.byType(RichText),
    );
    expect(report.inspectedCount, 1);
    expect(report.findings, hasLength(1));
  });

  testWidgets('keyed parent scope excludes siblings and ancestors', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Column(
          key: const ValueKey<String>('outer'),
          children: [
            Column(
              key: const ValueKey<String>('parent'),
              children: [clean('a'), truncated('b')],
            ),
            truncated('sibling'),
            clean('c'),
          ],
        ),
      ),
    );

    final scoped = tester.inspectText(
      scenario: declared,
      scope: find.byKey(const ValueKey<String>('parent')),
    );
    expect(scoped.inspectedCount, 2);
    expect(scoped.findings.map((f) => f.locator), ['b']);
    expect(scoped.findings.single.ordinal, 2);

    final whole = tester.inspectText(scenario: declared);
    expect(whole.inspectedCount, 4);
    expect(whole.findings.map((f) => f.locator), ['b', 'sibling']);
    expect(whole.findings.map((f) => f.ordinal), [2, 3]);
  });

  testWidgets('nested spans form one paragraph', (tester) async {
    final report = await pumpAndInspect(
      tester,
      const Text.rich(
        TextSpan(
          text: 'A',
          children: [
            TextSpan(
              text: 'B',
              children: [
                TextSpan(text: 'C'),
                TextSpan(text: 'D'),
              ],
            ),
            TextSpan(text: 'E'),
          ],
        ),
      ),
    );
    expect(report.inspectedCount, 1);
  });

  testWidgets('Offstage and inactive IndexedStack children are excluded', (
    tester,
  ) async {
    final report = await pumpAndInspect(
      tester,
      Column(
        children: [
          clean('visible'),
          Offstage(child: clean('offstage')),
          IndexedStack(
            index: 0,
            children: [clean('tab0'), clean('tab1'), truncated('tab2')],
          ),
        ],
      ),
    );
    expect(report.inspectedCount, 2);
    expect(report.findings, isEmpty);
  });

  testWidgets('a covered route is offstage and excluded', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Column(children: [clean('a'), truncated('b')])),
      ),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => Scaffold(body: clean('top'))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final report = tester.inspectText(scenario: declared);
    expect(report.inspectedCount, 1);
    expect(report.findings, isEmpty);
  });

  testWidgets('unbuilt and off-viewport lazy list children are excluded', (
    tester,
  ) async {
    // Default test view: 800×600 logical. itemExtent 100 → 6 onstage items.
    await tester.pumpWidget(
      MaterialApp(
        home: ListView.builder(
          itemCount: 1000,
          itemExtent: 100,
          itemBuilder: (context, i) => Text('Row $i'),
        ),
      ),
    );
    final report = tester.inspectText(scenario: declared);
    expect(report.inspectedCount, 6);
  });

  testWidgets('a scope matching nothing throws StateError', (tester) async {
    await tester.pumpWidget(host(clean('a')));
    expect(
      () => tester.inspectText(
        scenario: declared,
        scope: find.byKey(const ValueKey<String>('missing')),
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('matched no onstage element'),
        ),
      ),
    );
  });

  testWidgets('a scope matching only an offstage element throws', (
    tester,
  ) async {
    await tester.pumpWidget(host(Offstage(child: clean('hidden'))));
    expect(
      () => tester.inspectText(
        scenario: declared,
        scope: find.byKey(
          const ValueKey<String>('hidden'),
          skipOffstage: false,
        ),
      ),
      throwsStateError,
    );
  });

  testWidgets('a scope matching several roots throws StateError', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Column(
          children: [
            SizedBox(width: 100, child: clean('a')),
            SizedBox(width: 100, child: clean('b')),
          ],
        ),
      ),
    );
    expect(
      () =>
          tester.inspectText(scenario: declared, scope: find.byType(SizedBox)),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('matched 2 onstage elements'),
        ),
      ),
    );
  });

  testWidgets('no paragraphs yields incomplete coverage', (tester) async {
    final report = await pumpAndInspect(
      tester,
      const SizedBox(width: 10, height: 10),
    );
    expect(report.inspectedCount, 0);
    expect(report.isComplete, isFalse);
    expect(report.passed, isFalse);
    expect(report.issues.map((i) => i.code), [
      TextIssueCode.noEligibleParagraphs,
    ]);
    expect(report, isNot(hasNoTextClipping()));
  });

  testWidgets('each render object emits at most once', (tester) async {
    await tester.pumpWidget(
      host(
        Column(
          key: const ValueKey<String>('k1'),
          children: [
            KeyedSubtree(
              key: const ValueKey<String>('k2'),
              child: Column(children: [truncated('x'), truncated('y')]),
            ),
            truncated('z'),
          ],
        ),
      ),
    );
    final report = tester.inspectText(scenario: declared);
    final paragraphs = find.byType(RichText).evaluate().length;
    expect(report.inspectedCount, paragraphs);
    expect(report.findings, hasLength(3));
    expect(
      report.findings.map((f) => f.ordinal).toSet(),
      hasLength(report.findings.length),
    );
  });
}
