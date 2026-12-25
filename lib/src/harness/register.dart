import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../model/findings.dart';
import '../model/text_case.dart';
import '../model/text_exception.dart';
import '../policy/exceptions.dart';
import '../reporting/matcher.dart';
import '../scan/audit.dart';
import 'boundary.dart';
import 'validation.dart';

/// Builds a fresh fixture for one case. Wrap the audited content in a
/// `TextAuditBoundary` for the same scenario.
typedef TextCaseBuilder = Widget Function(TextCase scenario);

/// Waits for a known ready state after the first pump.
///
/// Pump a bounded number of frames until an explicit finder appears and
/// return after a complete frame. Avoid `pumpAndSettle` on fixtures that
/// animate continuously, and avoid real-time delays.
typedef TextCaseReady = Future<void> Function(
  WidgetTester tester,
  TextCase scenario,
);

/// Declares one widget test. Matches the shape of `testWidgets`.
typedef WidgetTestRegistrar = void Function(
  String description,
  WidgetTesterCallback body,
);

/// Registers one independent widget test per case, named `suite / id`, in
/// input order.
///
/// Each test:
/// 1. sets the view to the case's logical size at a device pixel ratio of 1,
/// 2. pumps `build(scenario)` once,
/// 3. awaits [ready] once, if given,
/// 4. checks the single onstage `TextAuditBoundary` inherits the case's size,
///    scale, direction and locale,
/// 5. audits the boundary subtree with the case's [exceptions] and expects
///    `hasNoTextClipping()`.
///
/// View overrides are reset when the test ends, including on failure.
/// Framework errors are left for `flutter_test` to report. The default path
/// never calls `pumpAndSettle`.
///
/// Throws [ArgumentError] before registering anything if [suite], any case
/// or any exception is invalid, the case list is empty, ids repeat, or an
/// exception names an unknown case. Call it from `main` or a `group`, never
/// inside another test.
void testTextCases(
  String suite, {
  required List<TextCase> cases,
  required TextCaseBuilder build,
  TextCaseReady? ready,
  List<TextException> exceptions = const [],
}) {
  registerTextCases(
    suite,
    cases: cases,
    build: build,
    ready: ready,
    exceptions: exceptions,
    register: (description, body) => testWidgets(description, body),
  );
}

/// Implementation of [testTextCases] with an injectable registrar.
void registerTextCases(
  String suite, {
  required List<TextCase> cases,
  required TextCaseBuilder build,
  TextCaseReady? ready,
  List<TextException> exceptions = const [],
  required WidgetTestRegistrar register,
}) {
  validateIdentifier(suite, 'suite');
  final snapshot = validateCases(cases);
  final rules = validateExceptions(
    exceptions,
    knownCaseIds: {for (final scenario in snapshot) scenario.id},
  );
  for (final scenario in snapshot) {
    final caseRules = List<TextException>.unmodifiable(
      rules.where((rule) => rule.caseId == scenario.id),
    );
    register('$suite / ${scenario.id}', (tester) async {
      ensureInspectionMode();
      final view = tester.view;
      try {
        view.devicePixelRatio = 1;
        view.physicalSize = scenario.size;
        await tester.pumpWidget(build(scenario));
        if (ready != null) {
          await ready(tester, scenario);
        }
        final marker = resolveBoundary(scenario);
        final report = auditScope(
          scenario: scenario,
          root: marker,
          exceptions: caseRules,
          source: ConfigurationSource.verifiedBoundary,
        );
        expect(report, hasNoTextClipping());
      } finally {
        view.resetPhysicalSize();
        view.resetDevicePixelRatio();
      }
    });
  }
}
