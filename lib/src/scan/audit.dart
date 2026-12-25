import 'package:flutter/widgets.dart';

import '../model/findings.dart';
import '../model/report.dart';
import '../model/text_case.dart';
import '../model/text_exception.dart';
import '../policy/exceptions.dart';
import 'probe.dart';
import 'scanner.dart';

/// Throws [StateError] unless asserts are enabled, as in debug widget tests.
///
/// The layout-pending guard needs `debugNeedsLayout`, which only exists in
/// debug mode.
void ensureInspectionMode() {
  var enabled = false;
  assert(() {
    enabled = true;
    return true;
  }());
  if (!enabled) {
    throw StateError(
      'text_clip_detector requires debug widget tests with asserts enabled. '
      'Run with `flutter test`, not in profile or release mode.',
    );
  }
}

/// Scans [root] (or the whole onstage tree), resolves the already validated
/// [exceptions] and freezes the report.
TextAuditReport auditScope({
  required TextCase scenario,
  required Element? root,
  required List<TextException> exceptions,
  required ConfigurationSource source,
}) {
  final records = scanParagraphs(root);
  final resolution = resolveExceptions(exceptions, records);

  final findings = <TextFinding>[];
  final issues = <TextIssue>[];
  var inspected = 0;
  for (final record in records) {
    switch (record.state) {
      case NotLaidOut():
        issues.add(
          TextIssue(
            code: TextIssueCode.paragraphNotLaidOut,
            ordinal: record.ordinal,
            locator: record.locator,
          ),
        );
      case Measured(
          :final size,
          :final overflow,
          :final maxLines,
          :final truncated,
        ):
        inspected++;
        if (truncated) {
          final reason = resolution.reasons[record.ordinal];
          findings.add(
            TextFinding(
              rule: TextRule.paragraphTruncated,
              ordinal: record.ordinal,
              locator: record.locator,
              size: size,
              overflow: overflow,
              maxLines: maxLines,
              disposition: reason == null
                  ? FindingDisposition.error
                  : FindingDisposition.suppressed,
              suppressionReason: reason,
            ),
          );
        }
    }
  }
  if (inspected == 0) {
    issues.insert(0, const TextIssue(code: TextIssueCode.noEligibleParagraphs));
  }
  issues.addAll(resolution.issues);

  return TextAuditReport(
    scenario: scenario,
    configurationSource: source,
    inspectedCount: inspected,
    findings: findings,
    issues: issues,
    exceptionOutcomes: resolution.outcomes,
  );
}
