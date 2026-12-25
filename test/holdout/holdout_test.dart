// Task 10.2 / 10.3 · Confusion matrix on the frozen holdout (R10.1, R10.2,
// R10.4). Prints a sanitized report; writes no files.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

import 'holdout_manifest.dart';

const _scenario = TextCase(id: 'holdout', size: Size(800, 600));

String _content(HoldoutFixture f) =>
    List.filled(f.words, 'a' * f.wordLength).join(' ');

TextStyle _style(HoldoutFixture f) => TextStyle(fontSize: f.fontSize);

Widget _paragraph(HoldoutFixture f) {
  final text = _content(f);
  const key = ValueKey<String>('subject');
  return switch (f.kind) {
    Kind.text => Text(
        text,
        key: key,
        style: _style(f),
        maxLines: f.maxLines,
        overflow: f.overflow,
      ),
    Kind.rich => Text.rich(
        TextSpan(
          children: [
            TextSpan(text: text.substring(0, text.length ~/ 2)),
            TextSpan(text: text.substring(text.length ~/ 2)),
          ],
        ),
        key: key,
        style: _style(f),
        maxLines: f.maxLines,
        overflow: f.overflow,
      ),
    Kind.richText => RichText(
        key: key,
        text: TextSpan(text: text, style: _style(f)),
        maxLines: f.maxLines,
        overflow: f.overflow,
        textScaler: TextScaler.linear(f.scale),
      ),
  };
}

Widget _fixture(HoldoutFixture f) {
  final box = Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: f.width, child: _paragraph(f)),
  );
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(800, 600),
      textScaler: TextScaler.linear(f.scale),
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: switch (f.wrapper) {
        Wrapper.none => box,
        Wrapper.scroll => SingleChildScrollView(child: box),
        Wrapper.list => ListView(children: [box]),
      },
    ),
  );
}

/// Unconstrained line count from TextPainter, independent of the detector.
int _layoutLines(HoldoutFixture f) {
  final painter = TextPainter(
    text: TextSpan(text: _content(f), style: _style(f)),
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.linear(f.scale),
  )..layout(maxWidth: f.width);
  final lines = painter.computeLineMetrics().length;
  painter.dispose();
  return lines;
}

Widget _excluded(Excluded scenario) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: switch (scenario) {
          Excluded.ancestorClip => const ClipRect(
              child: SizedBox(
                width: 20,
                height: 10,
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  maxWidth: 400,
                  child: Text('Complete paragraph'),
                ),
              ),
            ),
          Excluded.noWrapPaintOverflow => const SizedBox(
              width: 40,
              child: Text(
                'Label that cannot wrap',
                softWrap: false,
                overflow: TextOverflow.clip,
              ),
            ),
          Excluded.heightClip => const ClipRect(
              child: SizedBox(
                width: 60,
                height: 14,
                child: Text('Several words that wrap'),
              ),
            ),
          Excluded.customPaint => Column(
              children: [
                const Text('Visible label'),
                CustomPaint(
                    size: const Size(20, 10), painter: _TextPainterBox()),
              ],
            ),
          Excluded.editableText => const Column(
              children: [
                Text('Visible label'),
                SizedBox(width: 40, child: EditableTextHost()),
              ],
            ),
        },
      ),
    );

class _TextPainterBox extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: const TextSpan(text: 'Painted text that does not fit'),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.width);
    painter.paint(canvas, Offset.zero);
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A one-line editable field holding text wider than its box.
class EditableTextHost extends StatefulWidget {
  const EditableTextHost({super.key});

  @override
  State<EditableTextHost> createState() => _EditableTextHostState();
}

class _EditableTextHostState extends State<EditableTextHost> {
  final _controller = TextEditingController(text: 'Editable value too long');
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EditableText(
        controller: _controller,
        focusNode: _focus,
        style: const TextStyle(fontSize: 14),
        cursorColor: const Color(0xFF000000),
        backgroundCursorColor: const Color(0xFF808080),
        maxLines: 1,
      );
}

void main() {
  test('FlutterTest font advance is exactly 1em (labeling assumption)', () {
    for (final size in [10.0, 14.0, 20.0]) {
      final painter = TextPainter(
        text: TextSpan(
          text: 'aaaaa',
          style: TextStyle(fontSize: size),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      expect(painter.width, 5 * size);
      painter.dispose();
    }
  });

  test('manifest meets PRD denominators', () {
    final positives = holdout.where((f) => f.label == Label.positive).length;
    final negatives = holdout.where((f) => f.label == Label.negative).length;
    expect(positives, greaterThanOrEqualTo(30));
    expect(negatives, greaterThanOrEqualTo(40));
    expect(holdout.map((f) => f.id).toSet(), hasLength(holdout.length));
  });

  test('label arithmetic agrees with unconstrained TextPainter layout', () {
    final mismatched = [
      for (final f in holdout)
        if (_layoutLines(f) != f.expectedLines)
          '${f.id}: expected ${f.expectedLines}, laid out ${_layoutLines(f)}',
    ];
    expect(mismatched, isEmpty);
  });

  testWidgets('confusion matrix: sensitivity ≥ 90%, false-positive rate < 5%', (
    tester,
  ) async {
    var tp = 0, fn = 0, tn = 0, fp = 0, frameworkErrors = 0;
    final misses = <String>[];
    for (final f in holdout) {
      await tester.pumpWidget(_fixture(f));
      if (tester.takeException() != null) frameworkErrors++;
      final report = tester.inspectText(scenario: _scenario);
      expect(report.inspectedCount, 1, reason: f.id);
      // Raw detection: no exceptions are supplied.
      final detected = report.findings.isNotEmpty;
      switch ((f.label, detected)) {
        case (Label.positive, true):
          tp++;
        case (Label.positive, false):
          fn++;
          misses.add('${f.id} FN');
        case (Label.negative, false):
          tn++;
        case (Label.negative, true):
          fp++;
          misses.add('${f.id} FP');
      }
    }

    final excluded = <String>[];
    for (final scenario in Excluded.values) {
      await tester.pumpWidget(_excluded(scenario));
      tester.takeException();
      final report = tester.inspectText(scenario: _scenario);
      excluded.add(
        '${scenario.name}: ${report.findings.isEmpty ? 'not detected' : 'detected'}'
        ' (inspected ${report.inspectedCount})',
      );
    }

    final sensitivity = tp / (tp + fn);
    final fpr = fp / (fp + tn);
    // ignore: avoid_print
    print(
      [
        'HOLDOUT positives=${tp + fn} negatives=${tn + fp}',
        'TP=$tp FN=$fn TN=$tn FP=$fp',
        'sensitivity=${(sensitivity * 100).toStringAsFixed(1)}% '
            'falsePositiveRate=${(fpr * 100).toStringAsFixed(1)}%',
        'misclassified=${misses.isEmpty ? 'none' : misses.join(', ')}',
        'frameworkOverflowErrorsOnFixtures=$frameworkErrors',
        'EXCLUDED (not in denominator): ${excluded.join('; ')}',
      ].join('\n'),
    );
    expect(sensitivity, greaterThanOrEqualTo(0.9));
    expect(fpr, lessThan(0.05));
  });
}
