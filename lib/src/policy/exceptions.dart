import '../harness/validation.dart';
import '../model/findings.dart';
import '../model/text_exception.dart';
import '../scan/locator.dart';
import '../scan/probe.dart';
import '../scan/scanner.dart';

/// Validates [exceptions] and returns an unmodifiable snapshot.
///
/// Throws [ArgumentError] for a blank or padded case id, a blank key value,
/// a blank reason, a case id outside [knownCaseIds] or a duplicate
/// case-and-key pair.
List<TextException> validateExceptions(
  List<TextException> exceptions, {
  required Set<String> knownCaseIds,
}) {
  final snapshot = List<TextException>.unmodifiable(exceptions);
  final seen = <(String, String)>{};
  for (var i = 0; i < snapshot.length; i++) {
    final rule = snapshot[i];
    final name = 'exceptions[$i]';
    validateIdentifier(rule.caseId, '$name.caseId');
    if (rule.target.value.trim().isEmpty) {
      throw ArgumentError('key value must not be blank', '$name.target');
    }
    if (rule.reason.trim().isEmpty) {
      throw ArgumentError('must not be blank', '$name.reason');
    }
    if (!knownCaseIds.contains(rule.caseId)) {
      throw ArgumentError('does not match any audited case', '$name.caseId');
    }
    if (!seen.add((rule.caseId, rule.target.value))) {
      throw ArgumentError(
          'duplicates an earlier exception for the same case', '$name.target');
    }
  }
  return snapshot;
}

/// Outcome of resolving all exceptions for one case.
class ExceptionResolution {
  /// Creates a resolution.
  const ExceptionResolution({
    required this.reasons,
    required this.outcomes,
    required this.issues,
  });

  /// Suppression reason by paragraph ordinal, for applied exceptions only.
  final Map<int, String> reasons;

  /// One outcome per exception, in input order.
  final List<ExceptionOutcome> outcomes;

  /// Blocking issues for exceptions that were not applied.
  final List<TextIssue> issues;
}

/// Resolves every rule against all [records], clean ones included, before
/// any disposition changes.
///
/// A rule applies only if its key matches exactly one paragraph, that
/// paragraph reports truncation and no other rule resolves to it.
ExceptionResolution resolveExceptions(
  List<TextException> rules,
  List<ParagraphRecord> records,
) {
  final requested = {for (final rule in rules) rule.target.value};
  final index = <String, List<ParagraphRecord>>{};
  for (final record in records) {
    for (final key in record.keys) {
      if (requested.contains(key)) {
        (index[key] ??= []).add(record);
      }
    }
  }

  final statuses = <ExceptionStatus>[];
  final matched = <ParagraphRecord?>[];
  for (final rule in rules) {
    final matches = index[rule.target.value] ?? const [];
    if (matches.isEmpty) {
      statuses.add(ExceptionStatus.targetAbsent);
      matched.add(null);
    } else if (matches.length > 1) {
      statuses.add(ExceptionStatus.targetAmbiguous);
      matched.add(null);
    } else {
      final record = matches.single;
      matched.add(record);
      statuses.add(switch (record.state) {
        NotLaidOut() => ExceptionStatus.targetNotLaidOut,
        Measured(truncated: false) => ExceptionStatus.targetClean,
        Measured(truncated: true) => ExceptionStatus.applied,
      });
    }
  }

  final claims = <int, int>{};
  for (var i = 0; i < rules.length; i++) {
    final record = matched[i];
    if (record != null) {
      claims.update(record.ordinal, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  for (var i = 0; i < rules.length; i++) {
    final record = matched[i];
    if (record != null && claims[record.ordinal]! > 1) {
      statuses[i] = ExceptionStatus.overlapping;
    }
  }

  final reasons = <int, String>{};
  final outcomes = <ExceptionOutcome>[];
  final issues = <TextIssue>[];
  for (var i = 0; i < rules.length; i++) {
    final rule = rules[i];
    final record = matched[i];
    final status = statuses[i];
    outcomes.add(
      ExceptionOutcome(
        caseId: rule.caseId,
        target: rule.target.value,
        reason: rule.reason,
        status: status,
        ordinal: record?.ordinal,
      ),
    );
    final label = isSafeIdentifier(rule.target.value)
        ? rule.target.value
        : 'exceptions[$i]';
    final code = switch (status) {
      ExceptionStatus.applied => null,
      ExceptionStatus.targetAbsent => TextIssueCode.exceptionTargetAbsent,
      ExceptionStatus.targetAmbiguous => TextIssueCode.exceptionTargetAmbiguous,
      ExceptionStatus.targetClean => TextIssueCode.exceptionTargetClean,
      ExceptionStatus.targetNotLaidOut =>
        TextIssueCode.exceptionTargetNotLaidOut,
      ExceptionStatus.overlapping => TextIssueCode.overlappingExceptions,
    };
    if (code == null) {
      reasons[record!.ordinal] = rule.reason;
    } else {
      issues.add(
        TextIssue(code: code, ordinal: record?.ordinal, locator: label),
      );
    }
  }
  return ExceptionResolution(
    reasons: reasons,
    outcomes: outcomes,
    issues: issues,
  );
}
