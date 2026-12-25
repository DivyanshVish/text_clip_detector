// README snippets, compiled and run as written.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

void main() {
  // Quick start.
  testTextCases(
    'Checkout',
    cases: const [
      TextCase(id: 'regular', size: Size(390, 844)),
      TextCase(id: 'small-large', size: Size(320, 640), scale: 2),
    ],
    build: (scenario) => MaterialApp(
      locale: scenario.locale,
      home: TextAuditBoundary(
        scenario: scenario,
        child: const Scaffold(
          body: Center(child: Text('Confirm', key: ValueKey('confirm'))),
        ),
      ),
    ),
    ready: (tester, scenario) async {
      for (var i = 0; i < 10; i++) {
        if (find.byKey(const ValueKey('confirm')).evaluate().isNotEmpty) return;
        await tester.pump(const Duration(milliseconds: 16));
      }
      fail('Checkout did not become ready');
    },
  );

  // Inspecting deliberate truncation.
  testWidgets('the narrow CTA truncates', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 40,
            child: Text(
              'Confirm purchase',
              key: ValueKey('confirm'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );

    final report = tester.inspectText(
      scenario: const TextCase(id: 'narrow', size: Size(800, 600)),
      scope: find.byKey(const ValueKey('confirm')), // optional
    );

    expect(report.errors.single.locator, 'confirm');
    expect(report, isNot(hasNoTextClipping()));
  });

  // Reviewed exceptions.
  testTextCases(
    'Watchlist',
    cases: const [TextCase(id: 'small-large', size: Size(320, 640), scale: 2)],
    build: (scenario) => MaterialApp(
      home: TextAuditBoundary(
        scenario: scenario,
        child: const Scaffold(
          body: SizedBox(
            width: 120,
            child: Text(
              'Hindustan Aeronautics Limited',
              key: ValueKey<String>('instrument-name'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    ),
    exceptions: const [
      TextException(
        caseId: 'small-large',
        target: ValueKey<String>('instrument-name'),
        reason: 'The instrument detail screen shows the full name.',
      ),
    ],
  );
}
