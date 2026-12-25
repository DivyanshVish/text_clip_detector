import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

/// Default declared scenario for low-level inspection tests.
const declared = TextCase(id: 'unit', size: Size(800, 600));

/// Minimal host providing direction and a top-left origin.
Widget host(Widget child) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(alignment: Alignment.topLeft, child: child),
    );

/// A label that reports truncation: 40 px wide, one line, ellipsis.
Widget truncated(String key, {String text = 'A long label that truncates'}) =>
    SizedBox(
      width: 40,
      child: Text(
        text,
        key: ValueKey<String>(key),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

/// A short unconstrained label that fits.
Widget clean(String key, {String text = 'OK'}) =>
    Text(text, key: ValueKey<String>(key));

/// Pumps [child] in [host] and inspects it.
Future<TextAuditReport> pumpAndInspect(
  WidgetTester tester,
  Widget child, {
  TextCase scenario = declared,
  Finder? scope,
  List<TextException> exceptions = const [],
}) async {
  await tester.pumpWidget(host(child));
  return tester.inspectText(
    scenario: scenario,
    scope: scope,
    exceptions: exceptions,
  );
}
