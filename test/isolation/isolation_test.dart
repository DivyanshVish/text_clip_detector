// Task 8.2 · Scanner-only calls leave the view and tree unchanged (R8.2),
// and the library source avoids global handlers, timers, I/O and settling
// (R5.5, R8.3, R8.4).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import '../support/fixtures.dart';

void main() {
  testWidgets('inspectText preserves a manually configured view and tree', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 500);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    var builds = 0;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) {
            builds++;
            return KeyedSubtree(
              key: const ValueKey<String>('scope'),
              child: Column(children: [truncated('a'), clean('b')]),
            );
          },
        ),
      ),
    );
    final element = tester.element(find.byKey(const ValueKey<String>('a')));
    final buildsBefore = builds;
    final errorHandler = FlutterError.onError;

    tester.inspectText(scenario: declared);
    tester.inspectText(
      scenario: declared,
      scope: find.byKey(const ValueKey<String>('scope')),
      exceptions: const [
        TextException(
          caseId: 'unit',
          target: ValueKey<String>('a'),
          reason: 'Reviewed',
        ),
      ],
    );

    expect(tester.view.physicalSize, const Size(1000, 500));
    expect(tester.view.devicePixelRatio, 2);
    expect(builds, buildsBefore);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(element.dirty, isFalse);
    expect(
      identical(
        tester.element(find.byKey(const ValueKey<String>('a'))),
        element,
      ),
      isTrue,
    );
    expect(FlutterError.onError, same(errorHandler));
  });

  test('library source avoids handlers, timers, I/O and settling', () {
    const forbidden = [
      'FlutterError.onError',
      'takeException',
      'Timer',
      'Future.delayed',
      'pumpAndSettle(',
      'Isolate',
      'dart:io',
      'HttpClient',
      'print(',
      'package:flutter/src/',
      'dart:_',
    ];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      final code = file
          .readAsLinesSync()
          .map((line) => line.split('//').first)
          .join('\n');
      for (final token in forbidden) {
        expect(code, isNot(contains(token)), reason: '${file.path}: $token');
      }
    }
  });
}
