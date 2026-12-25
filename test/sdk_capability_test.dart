// Task 1.1 · SDK capability probe.
//
// Proves that the public APIs the design depends on exist and behave as
// expected on the SDK under test. Run this file first on every SDK in the CI
// matrix. If any expectation fails on a candidate floor, raise the floor.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

RenderParagraph _paragraphOf(WidgetTester tester, Key key) {
  final finder = find.descendant(
    of: find.byKey(key),
    matching: find.byType(RichText),
    matchRoot: true,
  );
  expect(finder, findsOneWidget);
  return tester.renderObject<RenderParagraph>(finder);
}

void _expectLaidOut(RenderParagraph paragraph) {
  expect(paragraph.attached, isTrue);
  expect(paragraph.hasSize, isTrue);
  var needsLayout = false;
  assert(() {
    needsLayout = paragraph.debugNeedsLayout;
    return true;
  }());
  expect(needsLayout, isFalse);
}

Widget _host(Widget child) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    );

void main() {
  test('debug assertions are enabled for widget tests', () {
    var assertsEnabled = false;
    assert(() {
      assertsEnabled = true;
      return true;
    }());
    expect(assertsEnabled, isTrue);
  });

  group('RenderParagraph.didExceedMaxLines', () {
    testWidgets('is false for a fully visible label', (tester) async {
      const key = ValueKey<String>('full');
      await tester.pumpWidget(_host(const Text('Confirm', key: key)));

      final paragraph = _paragraphOf(tester, key);
      _expectLaidOut(paragraph);
      expect(paragraph.didExceedMaxLines, isFalse);
    });

    testWidgets('is true for a narrow one-line ellipsis', (tester) async {
      const key = ValueKey<String>('narrow');
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 40,
            child: Text(
              'A deliberately long instrument name',
              key: key,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );

      final paragraph = _paragraphOf(tester, key);
      _expectLaidOut(paragraph);
      expect(paragraph.didExceedMaxLines, isTrue);
    });

    testWidgets('is true for multiline truncation without ellipsis', (
      tester,
    ) async {
      const key = ValueKey<String>('multiline');
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 60,
            child: Text(
              'One two three four five six seven eight nine ten',
              key: key,
              maxLines: 2,
            ),
          ),
        ),
      );

      final paragraph = _paragraphOf(tester, key);
      _expectLaidOut(paragraph);
      expect(paragraph.didExceedMaxLines, isTrue);
    });

    testWidgets('reports Text.rich at paragraph granularity', (tester) async {
      const key = ValueKey<String>('rich');
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 40,
            child: Text.rich(
              TextSpan(
                text: 'Return ',
                children: [
                  TextSpan(text: '12.5'),
                  TextSpan(text: ' percent per annum'),
                ],
              ),
              key: key,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );

      expect(
        find.descendant(of: find.byKey(key), matching: find.byType(RichText)),
        findsOneWidget,
      );
      final paragraph = _paragraphOf(tester, key);
      _expectLaidOut(paragraph);
      expect(paragraph.didExceedMaxLines, isTrue);
    });

    testWidgets('is false for an ancestor-only clip (documented blind spot)', (
      tester,
    ) async {
      const key = ValueKey<String>('clipped');
      await tester.pumpWidget(
        _host(
          const ClipRect(
            child: SizedBox(
              width: 20,
              height: 10,
              child: OverflowBox(
                alignment: Alignment.topLeft,
                maxWidth: 400,
                maxHeight: 400,
                child: Text('Complete paragraph', key: key),
              ),
            ),
          ),
        ),
      );

      final paragraph = _paragraphOf(tester, key);
      _expectLaidOut(paragraph);
      expect(paragraph.didExceedMaxLines, isFalse);
    });

    testWidgets(
        'is false for softWrap=false width overflow without maxLines '
        '(documented blind spot)', (tester) async {
      const key = ValueKey<String>('nowrap');
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 40,
            child: Text(
              'A long label that cannot wrap',
              key: key,
              softWrap: false,
              overflow: TextOverflow.clip,
            ),
          ),
        ),
      );

      final paragraph = _paragraphOf(tester, key);
      _expectLaidOut(paragraph);
      expect(paragraph.didExceedMaxLines, isFalse);
    });
  });

  group('test harness APIs', () {
    testWidgets('view overrides can be set and reset', (tester) async {
      final view = tester.view;
      final originalSize = view.physicalSize;
      final originalDpr = view.devicePixelRatio;
      try {
        view.devicePixelRatio = 1;
        view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(
          Builder(
            builder: (context) {
              final size = MediaQuery.sizeOf(context);
              return Text(
                '${size.width}x${size.height}',
                textDirection: TextDirection.ltr,
              );
            },
          ),
        );
        expect(find.text('320.0x640.0'), findsOneWidget);
      } finally {
        view.resetPhysicalSize();
        view.resetDevicePixelRatio();
      }
      expect(view.physicalSize, originalSize);
      expect(view.devicePixelRatio, originalDpr);
    });

    testWidgets('TextScaler.linear scales within tolerance', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Builder(
            builder: (context) {
              final scaler = MediaQuery.textScalerOf(context);
              expect(scaler.scale(12), closeTo(24, 0.001));
              expect(scaler.scale(24), closeTo(48, 0.001));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    });

    testWidgets('byElementPredicate skips offstage paragraphs', (tester) async {
      await tester.pumpWidget(
        _host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Onstage'),
              Offstage(child: Text('Offstage')),
            ],
          ),
        ),
      );

      bool ownsParagraph(Element element) =>
          element is RenderObjectElement &&
          element.renderObject is RenderParagraph;

      expect(find.byElementPredicate(ownsParagraph), findsOneWidget);
      expect(
        find.byElementPredicate(ownsParagraph, skipOffstage: false),
        findsNWidgets(2),
      );
    });
  });
}
