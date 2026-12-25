// Task 2.2 / 2.3 · Real matrix registration (R2.1, R2.3, R2.4, R9.2).
//
// The trailing tests depend on the matrix tests above them, which flutter_test
// runs in declaration order within one file.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

final _buildCalls = <String>[];
final _readyCalls = <String>[];
final _observed = <String, String>{};

const _cases = [
  TextCase(id: 'regular', size: Size(390, 844)),
  TextCase(id: 'small-large', size: Size(320, 640), scale: 2),
  TextCase(
    id: 'animated',
    size: Size(600, 400),
    locale: Locale('ar'),
    direction: TextDirection.rtl,
  ),
];

void main() {
  testTextCases(
    'Matrix',
    cases: _cases,
    build: (scenario) {
      _buildCalls.add(scenario.id);
      return MaterialApp(
        locale: scenario.locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: TextAuditBoundary(
          scenario: scenario,
          child: Builder(
            builder: (context) {
              final size = MediaQuery.sizeOf(context);
              _observed[scenario.id] = [
                '${size.width}x${size.height}',
                MediaQuery.textScalerOf(context).scale(10).toString(),
                Directionality.of(context).name,
                Localizations.localeOf(context).languageCode,
              ].join(' ');
              return Scaffold(
                key: const ValueKey<String>('fixture'),
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Ready'),
                      // Never settles. pumpAndSettle would time out here.
                      if (scenario.id == 'animated')
                        const CircularProgressIndicator(),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    },
    ready: (tester, scenario) async {
      // Called after the first pump: the fixture is already mounted.
      expect(find.byKey(const ValueKey<String>('fixture')), findsOneWidget);
      _readyCalls.add(scenario.id);
      // A bounded wait on an animated fixture.
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    },
  );

  test('built a fresh fixture once per case, in order', () {
    expect(_buildCalls, ['regular', 'small-large', 'animated']);
  });

  test('invoked ready exactly once per case, in order', () {
    expect(_readyCalls, ['regular', 'small-large', 'animated']);
  });

  test('exposed logical viewport at DPR 1, scale, direction and locale', () {
    expect(_observed, {
      'regular': '390.0x844.0 10.0 ltr en',
      'small-large': '320.0x640.0 20.0 ltr en',
      'animated': '600.0x400.0 10.0 rtl ar',
    });
  });

  testWidgets('a following test sees the default view', (tester) async {
    expect(tester.view.devicePixelRatio, 3.0);
    expect(tester.view.physicalSize, const Size(2400, 1800));
  });
}
