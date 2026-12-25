import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../model/findings.dart';
import '../model/report.dart';
import '../model/text_case.dart';
import '../model/text_exception.dart';
import '../policy/exceptions.dart';
import '../scan/audit.dart';
import 'validation.dart';

/// Low-level inspection of the current widget tree.
extension TextClipInspection on WidgetTester {
  /// Inspects onstage paragraphs after the last pump and returns the report
  /// without asserting on it. Use `expect(report, hasNoTextClipping())` to
  /// assert.
  ///
  /// [scenario] is caller-declared metadata. It is recorded as
  /// [ConfigurationSource.declared] and not applied to the view. Every
  /// [exceptions] entry must use `scenario.id` as its case id.
  ///
  /// With [scope], only the single onstage element it matches and its
  /// descendants are inspected. Throws [StateError] if it matches no onstage
  /// element or several, and [ArgumentError] for an invalid scenario or
  /// exception list.
  ///
  /// Reads the tree only. It does not pump, rebuild or change view settings.
  TextAuditReport inspectText({
    required TextCase scenario,
    Finder? scope,
    List<TextException> exceptions = const [],
  }) {
    ensureInspectionMode();
    validateTextCase(scenario);
    final rules = validateExceptions(exceptions, knownCaseIds: {scenario.id});
    return auditScope(
      scenario: scenario,
      root: scope == null ? null : resolveScopeRoot(scope),
      exceptions: rules,
      source: ConfigurationSource.declared,
    );
  }
}

/// Resolves [scope] to exactly one onstage element.
///
/// The error message omits the finder description, which can contain text.
Element resolveScopeRoot(Finder scope) {
  final onstage = Set<Element>.identity()
    ..addAll(find.byElementPredicate((_) => true).evaluate());
  final roots = Set<Element>.identity()
    ..addAll(scope.evaluate().where(onstage.contains));
  if (roots.isEmpty) {
    throw StateError(
      'The scope finder matched no onstage element. Pump until the scope is '
      'mounted, or omit scope to inspect the whole tree.',
    );
  }
  if (roots.length > 1) {
    throw StateError(
      'The scope finder matched ${roots.length} onstage elements. Exactly one '
      'root is required. Narrow it, for example with a unique key.',
    );
  }
  return roots.single;
}
