import 'package:flutter/foundation.dart';

import 'findings.dart';
import 'text_case.dart';

/// Immutable result of auditing one case.
///
/// Holds no widgets, elements, render objects or paragraph text. Collections
/// are unmodifiable snapshots. Equality compares every field, so two scans of
/// an unchanged tree produce equal reports.
@immutable
class TextAuditReport {
  /// Creates a report. Lists are copied.
  ///
  /// Reports are normally produced by `inspectText` and `testTextCases`.
  /// Construct one directly only in tests or tooling; the fields are not
  /// cross-checked.
  TextAuditReport({
    required this.scenario,
    required this.configurationSource,
    required this.inspectedCount,
    required List<TextFinding> findings,
    required List<TextIssue> issues,
    required List<ExceptionOutcome> exceptionOutcomes,
  })  : findings = List.unmodifiable(findings),
        issues = List.unmodifiable(issues),
        exceptionOutcomes = List.unmodifiable(exceptionOutcomes),
        errors = List.unmodifiable(
          findings.where((f) => f.disposition == FindingDisposition.error),
        ),
        suppressed = List.unmodifiable(
          findings.where((f) => f.disposition == FindingDisposition.suppressed),
        );

  /// The audited case.
  final TextCase scenario;

  /// Whether [scenario] was verified in the tree or only declared.
  final ConfigurationSource configurationSource;

  /// Number of laid-out paragraphs inspected.
  final int inspectedCount;

  /// All findings in traversal order, suppressed ones included.
  final List<TextFinding> findings;

  /// Coverage issues in traversal order, then exception issues in input
  /// order.
  final List<TextIssue> issues;

  /// One outcome per exception, in input order.
  final List<ExceptionOutcome> exceptionOutcomes;

  /// Unsuppressed findings.
  final List<TextFinding> errors;

  /// Findings suppressed by a valid exception.
  final List<TextFinding> suppressed;

  /// At least one paragraph was inspected and no coverage issue was found.
  bool get isComplete =>
      inspectedCount > 0 && !issues.any((issue) => issue.code.coverage);

  /// Whether any exception was stale, ambiguous or overlapping.
  bool get hasConfigurationIssues =>
      issues.any((issue) => !issue.code.coverage);

  /// Complete coverage, valid exceptions and no unsuppressed findings.
  bool get passed => isComplete && !hasConfigurationIssues && errors.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is TextAuditReport &&
      other.scenario == scenario &&
      other.configurationSource == configurationSource &&
      other.inspectedCount == inspectedCount &&
      listEquals(other.findings, findings) &&
      listEquals(other.issues, issues) &&
      listEquals(other.exceptionOutcomes, exceptionOutcomes);

  @override
  int get hashCode => Object.hash(
        scenario,
        configurationSource,
        inspectedCount,
        Object.hashAll(findings),
        Object.hashAll(issues),
        Object.hashAll(exceptionOutcomes),
      );

  @override
  String toString() =>
      'TextAuditReport(inspected: $inspectedCount, errors: ${errors.length}, '
      'suppressed: ${suppressed.length}, issues: ${issues.length}, '
      'passed: $passed)';
}
