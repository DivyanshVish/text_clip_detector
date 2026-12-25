// PRD §7 acceptance examples. "Broken layout" runs as a child command in
// tool/check_isolation.dart (framework-error) because it must fail.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import 'support/fonts.dart';
import 'support/localized.dart';

Future<TextAuditReport> _audit(
  WidgetTester tester,
  TextCase scenario,
  Widget Function(BuildContext context) body, {
  Finder? scope,
  List<TextException> exceptions = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = scenario.size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(localizedApp(scenario, body));
  return tester.inspectText(
    scenario: scenario,
    scope: scope,
    exceptions: exceptions,
  );
}

void main() {
  setUpAll(loadFixtureFonts);

  testWidgets('Checkout: long localized one-line CTA fails with evidence', (
    tester,
  ) async {
    const scenario = TextCase(
      id: 'de-compact-2x',
      size: Size(320, 640),
      scale: 2,
      locale: Locale('de'),
    );
    final report = await _audit(
      tester,
      scenario,
      (context) => Center(
        child: SizedBox(
          width: 160,
          child: FilledButton(
            onPressed: () {},
            child: Text(
              confirmFor(context),
              key: const ValueKey<String>('confirm'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
    final finding = report.errors.single;
    expect(finding.locator, 'confirm');
    expect(finding.maxLines, 1);
    expect(finding.overflow, TextOverflow.ellipsis);
    expect(report, isNot(hasNoTextClipping()));
  });

  testWidgets('Watchlist: shortened name passes only with an exception', (
    tester,
  ) async {
    const scenario = TextCase(id: 'watchlist', size: Size(320, 640));
    Widget tile(BuildContext context) => const ListTile(
          title: Text(
            'Hindustan Aeronautics Limited Equity Shares',
            key: ValueKey<String>('instrument-name'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text('₹4,210.55'),
        );

    final without = await _audit(tester, scenario, tile);
    expect(without.errors.single.locator, 'instrument-name');
    expect(without, isNot(hasNoTextClipping()));

    final withException = tester.inspectText(
      scenario: scenario,
      exceptions: const [
        TextException(
          caseId: 'watchlist',
          target: ValueKey<String>('instrument-name'),
          reason: 'Instrument detail screen shows the full name.',
        ),
      ],
    );
    expect(
      withException.suppressed.single.suppressionReason,
      contains('detail'),
    );
    expect(
      withException.exceptionOutcomes.single.status,
      ExceptionStatus.applied,
    );
    expect(withException, hasNoTextClipping());
  });

  testWidgets('Authentication: labels inspected, editable content skipped', (
    tester,
  ) async {
    const scenario = TextCase(id: 'auth', size: Size(390, 844));
    final report = await _audit(
      tester,
      scenario,
      (context) => Column(
        children: [
          TextField(
            controller: TextEditingController(text: '+91 98765 43210'),
            decoration: const InputDecoration(labelText: 'Phone number'),
          ),
          FilledButton(
            onPressed: () {},
            child: const Text('Continue', key: ValueKey<String>('continue')),
          ),
        ],
      ),
    );
    // Floating label and Continue. The typed value is a RenderEditable.
    expect(report.inspectedCount, 2);
    expect(report, hasNoTextClipping());
  });

  testWidgets('Article: complete paragraph below the fold is not flagged', (
    tester,
  ) async {
    const scenario = TextCase(id: 'article', size: Size(390, 844), scale: 2);
    final report = await _audit(
      tester,
      scenario,
      (context) => SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 3000),
            const Text(
              'A long paragraph rendered below the visible viewport keeps all '
              'of its text because nothing limits its lines.',
              key: ValueKey<String>('below-fold'),
            ),
          ],
        ),
      ),
    );
    expect(report.inspectedCount, 1);
    expect(report, hasNoTextClipping());
  });

  testWidgets('RTL: Arabic evidence with correct case metadata', (
    tester,
  ) async {
    const scenario = TextCase(
      id: 'ar-compact-2x',
      size: Size(320, 640),
      scale: 2,
      locale: Locale('ar'),
      direction: TextDirection.rtl,
    );
    final report = await _audit(
      tester,
      scenario,
      (context) => Center(
        child: SizedBox(
          width: 80,
          child: Text(
            confirmFor(context),
            key: const ValueKey<String>('confirm'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
    expect(
      Directionality.of(tester.element(find.byKey(const ValueKey('confirm')))),
      TextDirection.rtl,
    );
    expect(report.scenario.direction, TextDirection.rtl);
    expect(report.scenario.locale, const Locale('ar'));
    expect(report.errors.single.locator, 'confirm');
  });

  testWidgets('Empty loading state fails coverage', (tester) async {
    const scenario = TextCase(id: 'loading', size: Size(390, 844));
    final report = await _audit(
      tester,
      scenario,
      (context) => const Center(child: CircularProgressIndicator()),
    );
    expect(report.isComplete, isFalse);
    expect(report, isNot(hasNoTextClipping()));
  });

  testWidgets('Ancestor-only clip is a documented v0.1 blind spot', (
    tester,
  ) async {
    const scenario = TextCase(id: 'clip', size: Size(390, 844));
    final report = await _audit(
      tester,
      scenario,
      (context) => const Center(
        child: ClipRect(
          child: SizedBox(
            width: 30,
            height: 12,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: 400,
              child: Text('Complete paragraph cropped by an ancestor'),
            ),
          ),
        ),
      ),
    );
    // Not detected in v0.1. Planned as an advisory warning in v0.5.
    expect(report, hasNoTextClipping());
  });
}
