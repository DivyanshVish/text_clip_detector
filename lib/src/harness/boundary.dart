import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../model/text_case.dart';
import '../scan/locator.dart';

/// Applies a case's text scale and direction to [child] and marks the
/// subtree that `testTextCases` audits.
///
/// Place it below `MaterialApp` (or `WidgetsApp`) so the app's
/// `Localizations` and `MediaQuery` are above it. Configure the app's
/// `locale`, `supportedLocales` and delegates from the scenario yourself.
///
/// The boundary applies the case's text scale and direction itself. The
/// logical size and locale come from the app and the view; the harness
/// checks all four at the marker and fails on a mismatch, for example a
/// locale the app fell back from. A `MediaQuery` or `Directionality` placed
/// below this widget can still override scale or direction for its own
/// subtree; that is not detected.
class TextAuditBoundary extends StatelessWidget {
  /// Creates a boundary for [scenario].
  const TextAuditBoundary({
    super.key,
    required this.scenario,
    required this.child,
  });

  /// The case being built.
  final TextCase scenario;

  /// The audited subtree.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Requires the app's MediaQuery, so a fixture without one fails loudly.
    final base = MediaQuery.of(context);
    return MediaQuery(
      data: base.copyWith(textScaler: TextScaler.linear(scenario.scale)),
      child: Directionality(
        textDirection: scenario.direction,
        child: TextAuditMarker(scenario: scenario, child: child),
      ),
    );
  }
}

/// Marker below the boundary's inherited widgets. Not exported.
class TextAuditMarker extends StatelessWidget {
  /// Creates a marker.
  const TextAuditMarker({
    super.key,
    required this.scenario,
    required this.child,
  });

  /// The case the boundary was built for.
  final TextCase scenario;

  /// The audited subtree.
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

const double _tolerance = 0.001;

bool _close(double a, double b) => (a - b).abs() <= _tolerance;

/// Whether [actual] satisfies [expected]: same language, and the same script
/// and country wherever [expected] specifies them.
bool localeSatisfies(Locale? actual, Locale expected) =>
    actual != null &&
    actual.languageCode == expected.languageCode &&
    (expected.scriptCode == null || actual.scriptCode == expected.scriptCode) &&
    (expected.countryCode == null ||
        actual.countryCode == expected.countryCode);

/// Differences between the configuration inherited at [marker] and
/// [scenario]. Empty when they agree.
///
/// Reads inherited widgets without registering dependencies.
List<String> boundaryMismatches(Element marker, TextCase scenario) {
  final problems = <String>[];
  final built = (marker.widget as TextAuditMarker).scenario;
  if (built != scenario) {
    problems.add(
      'the boundary was built for case "${displayLabel(built.id, 'case')}"',
    );
  }

  final media = marker.getInheritedWidgetOfExactType<MediaQuery>()?.data;
  if (media == null) {
    problems.add('no MediaQuery above the boundary');
  } else {
    final size = media.size;
    if (!_close(size.width, scenario.size.width) ||
        !_close(size.height, scenario.size.height)) {
      problems.add(
        'logical size is ${size.width}×${size.height}, expected '
        '${scenario.size.width}×${scenario.size.height}',
      );
    }
    for (final fontSize in const [12.0, 24.0]) {
      final scaled = media.textScaler.scale(fontSize);
      if (!_close(scaled, fontSize * scenario.scale)) {
        problems.add(
          'text scale maps $fontSize to $scaled, expected '
          '${fontSize * scenario.scale}',
        );
      }
    }
  }

  final direction =
      marker.getInheritedWidgetOfExactType<Directionality>()?.textDirection;
  if (direction != scenario.direction) {
    problems.add(
      'text direction is ${direction?.name ?? 'missing'}, expected '
      '${scenario.direction.name}',
    );
  }

  final locale = marker.findAncestorWidgetOfExactType<Localizations>()?.locale;
  if (!localeSatisfies(locale, scenario.locale)) {
    problems.add(
      'locale is ${locale?.toLanguageTag() ?? 'missing'}, expected '
      '${scenario.locale.toLanguageTag()}. Set the app locale from the '
      'scenario and include it in supportedLocales with matching delegates',
    );
  }
  return problems;
}

/// Finds the single onstage marker and verifies it, failing the test with a
/// descriptive message otherwise.
Element resolveBoundary(TextCase scenario) {
  final markers = find.byType(TextAuditMarker).evaluate().toList();
  if (markers.isEmpty) {
    fail(
      'No onstage TextAuditBoundary found. Wrap the fixture content in '
      'TextAuditBoundary(scenario: scenario, child: ...) below MaterialApp.',
    );
  }
  if (markers.length > 1) {
    fail(
      'Found ${markers.length} onstage TextAuditBoundary widgets. Exactly one '
      'is required.',
    );
  }
  final marker = markers.single;
  final problems = boundaryMismatches(marker, scenario);
  if (problems.isNotEmpty) {
    fail(
      'TextAuditBoundary does not match case '
      '"${displayLabel(scenario.id, 'case')}":\n'
      '${problems.map((p) => '  - $p').join('\n')}',
    );
  }
  return marker;
}
