import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';
import 'package:text_clip_detector_example/main.dart';

/// Fonts bundled with the package's tests (SIL OFL 1.1, see test/fonts).
Future<void> loadFonts() async {
  for (final (family, file) in const [
    ('NotoSans', 'NotoSans.ttf'),
    ('NotoSansArabic', 'NotoSansArabic.ttf'),
    ('NotoSansDevanagari', 'NotoSansDevanagari.ttf'),
  ]) {
    final bytes = File('../test/fonts/$file').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
  }
}

const cases = [
  TextCase(id: 'en-regular', size: Size(390, 844)),
  TextCase(id: 'en-compact-2x', size: Size(320, 640), scale: 2),
  TextCase(
    id: 'de-compact-2x',
    size: Size(320, 640),
    scale: 2,
    locale: Locale('de'),
  ),
  TextCase(
    id: 'hi-compact-2x',
    size: Size(320, 640),
    scale: 2,
    locale: Locale('hi'),
  ),
  TextCase(
    id: 'ar-compact-2x',
    size: Size(320, 640),
    scale: 2,
    locale: Locale('ar'),
    direction: TextDirection.rtl,
  ),
];

/// The instrument name is ellipsized on purpose in every case.
final exceptions = [
  for (final scenario in cases)
    TextException(
      caseId: scenario.id,
      target: const ValueKey<String>('instrument-name'),
      reason: 'The instrument detail screen shows the full name.',
    ),
];

void main() {
  setUpAll(loadFonts);

  // One independent test per case: "Checkout / en-regular", ...
  testTextCases(
    'Checkout',
    cases: cases,
    exceptions: exceptions,
    build: (scenario) => ExampleApp(
      locale: scenario.locale,
      builder: (context, child) =>
          TextAuditBoundary(scenario: scenario, child: child!),
    ),
    // Bounded readiness: wait for the CTA, never pumpAndSettle.
    ready: (tester, scenario) async {
      for (var i = 0; i < 5; i++) {
        if (find
            .byKey(const ValueKey<String>('confirm'))
            .evaluate()
            .isNotEmpty) {
          return;
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      fail('Checkout page did not become ready');
    },
  );

  // A deliberately truncated label asserted as a finding. This test passes
  // because it expects the finding; it does not use hasNoTextClipping.
  testWidgets('inspectText reports a deliberately truncated CTA', (
    tester,
  ) async {
    const scenario = TextCase(id: 'narrow-cta', size: Size(800, 600));
    await tester.pumpWidget(
      MaterialApp(
        theme: exampleTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: FilledButton(
                onPressed: () {},
                child: const Text(
                  'Confirm purchase',
                  key: ValueKey<String>('confirm'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final report = tester.inspectText(scenario: scenario);
    final finding = report.errors.single;
    expect(finding.rule, TextRule.paragraphTruncated);
    expect(finding.locator, 'confirm');
    expect(finding.overflow, TextOverflow.ellipsis);
    expect(report, isNot(hasNoTextClipping()));
  });
}
