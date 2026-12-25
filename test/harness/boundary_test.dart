// Task 9 · Localized cases and boundary verification (R9.1–R9.4), P7.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/src/harness/boundary.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import '../support/fonts.dart';
import '../support/localized.dart';

final _effective = <String, String>{};

const _matrix = [
  TextCase(id: 'en-regular', size: Size(390, 844)),
  TextCase(id: 'de-regular', size: Size(390, 844), locale: Locale('de')),
  TextCase(id: 'hi-regular', size: Size(390, 844), locale: Locale('hi')),
  TextCase(
    id: 'ar-regular',
    size: Size(390, 844),
    locale: Locale('ar'),
    direction: TextDirection.rtl,
  ),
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

Widget _label(BuildContext context, String id) {
  _effective[id] = [
    MediaQuery.sizeOf(context).width.toStringAsFixed(0),
    MediaQuery.textScalerOf(context).scale(10).toStringAsFixed(1),
    Directionality.of(context).name,
    Localizations.localeOf(context).languageCode,
  ].join(' ');
  return Padding(
    padding: const EdgeInsets.all(16),
    child: FilledButton(
      onPressed: () {},
      child: Text(confirmFor(context), key: const ValueKey<String>('confirm')),
    ),
  );
}

void main() {
  setUpAll(loadFixtureFonts);

  group('P7 localized matrix', () {
    testTextCases(
      'Localized',
      cases: _matrix,
      build: (scenario) =>
          localizedApp(scenario, (context) => _label(context, scenario.id)),
    );

    test('effective values reached the inspected subtree', () {
      expect(_effective, {
        'en-regular': '390 10.0 ltr en',
        'de-regular': '390 10.0 ltr de',
        'hi-regular': '390 10.0 ltr hi',
        'ar-regular': '390 10.0 rtl ar',
        'en-compact-2x': '320 20.0 ltr en',
        'de-compact-2x': '320 20.0 ltr de',
        'hi-compact-2x': '320 20.0 ltr hi',
        'ar-compact-2x': '320 20.0 rtl ar',
      });
    });
  });

  group('boundary failures', () {
    Future<void> pumpCase(WidgetTester tester, TextCase scenario, Widget app) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = scenario.size;
      addTearDown(tester.view.reset);
      return tester.pumpWidget(app);
    }

    Matcher failsWith(String text) => throwsA(
          isA<TestFailure>()
              .having((e) => e.message, 'message', contains(text)),
        );

    const ar = TextCase(
      id: 'ar',
      size: Size(320, 640),
      locale: Locale('ar'),
      direction: TextDirection.rtl,
    );

    testWidgets('missing boundary', (tester) async {
      await pumpCase(tester, ar, const MaterialApp(home: Text('x')));
      expect(
        () => resolveBoundary(ar),
        failsWith('No onstage TextAuditBoundary found'),
      );
    });

    testWidgets('duplicate boundaries', (tester) async {
      await pumpCase(
        tester,
        ar,
        localizedApp(
          ar,
          (_) => const TextAuditBoundary(scenario: ar, child: Text('x')),
        ),
      );
      expect(() => resolveBoundary(ar), failsWith('Found 2 onstage'));
    });

    testWidgets('locale fallback to an unsupported locale', (tester) async {
      await pumpCase(
        tester,
        ar,
        localizedApp(
          ar,
          (_) => const Text('x'),
          supportedLocales: const [Locale('en')],
        ),
      );
      expect(() => resolveBoundary(ar), failsWith('locale is en, expected ar'));
    });

    testWidgets('locale region must match when the case specifies one', (
      tester,
    ) async {
      const deDe = TextCase(
        id: 'de-DE',
        size: Size(320, 640),
        locale: Locale('de', 'DE'),
      );
      await pumpCase(
        tester,
        deDe,
        localizedApp(
          deDe,
          (_) => const Text('x'),
          supportedLocales: const [Locale('de')],
        ),
      );
      expect(
        () => resolveBoundary(deDe),
        failsWith('locale is de, expected de-DE'),
      );
    });

    testWidgets('view size not applied', (tester) async {
      await tester.pumpWidget(localizedApp(ar, (_) => const Text('x')));
      expect(
        () => resolveBoundary(ar),
        failsWith('logical size is 800.0×600.0, expected 320.0×640.0'),
      );
    });

    testWidgets('boundary built for another case', (tester) async {
      const other = TextCase(id: 'other', size: Size(320, 640), scale: 2);
      await pumpCase(tester, ar, localizedApp(other, (_) => const Text('x')));
      void failure() => resolveBoundary(ar);
      expect(failure, failsWith('the boundary was built for case "other"'));
      expect(failure, failsWith('text scale maps 12.0 to 24.0, expected 12.0'));
      expect(failure, failsWith('text direction is ltr, expected rtl'));
      expect(failure, failsWith('locale is en, expected ar'));
    });

    testWidgets('documented limitation: overrides below the marker', (
      tester,
    ) async {
      const scaled = TextCase(id: 'scaled', size: Size(320, 640), scale: 2);
      double? effective;
      await pumpCase(
        tester,
        scaled,
        localizedApp(
          scaled,
          (context) => MediaQuery.withNoTextScaling(
            child: Builder(
              builder: (inner) {
                effective = MediaQuery.textScalerOf(inner).scale(10);
                return const Text('x');
              },
            ),
          ),
        ),
      );
      // The marker sees 2×, so verification passes even though the label
      // below the override renders at 1×.
      expect(() => resolveBoundary(scaled), returnsNormally);
      expect(effective, 10);
    });
  });

  test('localeSatisfies', () {
    expect(
      localeSatisfies(const Locale('en', 'US'), const Locale('en')),
      isTrue,
    );
    expect(
      localeSatisfies(const Locale('en'), const Locale('en', 'US')),
      isFalse,
    );
    expect(localeSatisfies(null, const Locale('en')), isFalse);
    expect(
      localeSatisfies(
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      ),
      isFalse,
    );
  });
}
