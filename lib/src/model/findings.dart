import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';

/// Stable identifiers for detection rules.
enum TextRule {
  /// The paragraph reported `RenderParagraph.didExceedMaxLines` after layout,
  /// including deliberately configured ellipsis.
  paragraphTruncated;

  /// Remediation hint shown with findings for this rule.
  String get hint => switch (this) {
        paragraphTruncated =>
          'Allow wrapping or increase the available width or height. '
              'If the truncation is intentional, add a TextException for this key.',
      };
}

/// Whether a finding blocks the matcher.
enum FindingDisposition {
  /// Unsuppressed. The matcher fails.
  error,

  /// Matched by exactly one valid [TextException]. Retained for review.
  suppressed,
}

/// Where the case metadata in a report comes from.
enum ConfigurationSource {
  /// Supplied by the caller to `inspectText`. Not checked against the tree.
  declared,

  /// Verified at the `TextAuditBoundary` marker by `testTextCases`.
  verifiedBoundary,
}

/// Evidence for one paragraph that reported truncation.
///
/// Contains no paragraph text, widget descriptions or tree references.
@immutable
class TextFinding {
  /// Creates a finding.
  const TextFinding({
    required this.rule,
    required this.ordinal,
    required this.locator,
    required this.size,
    required this.overflow,
    required this.maxLines,
    required this.disposition,
    this.suppressionReason,
  });

  /// Rule that produced this finding.
  final TextRule rule;

  /// 1-based position of the paragraph among the case's candidates, in
  /// traversal order.
  final int ordinal;

  /// Closest safe key, or `#ordinal`.
  final String locator;

  /// Laid-out logical size of the paragraph box.
  final Size size;

  /// The paragraph's overflow mode.
  final TextOverflow overflow;

  /// The paragraph's `maxLines`, when set.
  final int? maxLines;

  /// Whether this finding blocks the matcher.
  final FindingDisposition disposition;

  /// Reason of the exception that suppressed this finding.
  final String? suppressionReason;

  /// Suggested corrective action.
  String get hint => rule.hint;

  @override
  bool operator ==(Object other) =>
      other is TextFinding &&
      other.rule == rule &&
      other.ordinal == ordinal &&
      other.locator == locator &&
      other.size == size &&
      other.overflow == overflow &&
      other.maxLines == maxLines &&
      other.disposition == disposition &&
      other.suppressionReason == suppressionReason;

  @override
  int get hashCode => Object.hash(
        rule,
        ordinal,
        locator,
        size,
        overflow,
        maxLines,
        disposition,
        suppressionReason,
      );

  @override
  String toString() =>
      'TextFinding(${rule.name}, $locator, #$ordinal, ${disposition.name})';
}

/// Codes for coverage and configuration issues. Every issue blocks the
/// matcher.
enum TextIssueCode {
  /// The scope contained no laid-out paragraph.
  noEligibleParagraphs(coverage: true),

  /// A candidate paragraph was detached, unsized or awaiting layout.
  paragraphNotLaidOut(coverage: true),

  /// An exception's key matched no paragraph in scope.
  exceptionTargetAbsent(coverage: false),

  /// An exception's key matched more than one paragraph.
  exceptionTargetAmbiguous(coverage: false),

  /// An exception's paragraph no longer reports truncation.
  exceptionTargetClean(coverage: false),

  /// An exception's paragraph was not laid out, so it could not be checked.
  exceptionTargetNotLaidOut(coverage: false),

  /// Several exceptions resolved to the same paragraph.
  overlappingExceptions(coverage: false);

  const TextIssueCode({required this.coverage});

  /// Whether the issue makes coverage incomplete. Otherwise it is a blocking
  /// configuration issue.
  final bool coverage;

  /// What the issue means and how to resolve it.
  String get explanation => switch (this) {
        noEligibleParagraphs =>
          'No laid-out paragraph was inspected. Check the scope and wait for a '
              'ready state before auditing.',
        paragraphNotLaidOut =>
          'A paragraph was detached, unsized or awaiting layout. Pump a complete '
              'frame before auditing.',
        exceptionTargetAbsent =>
          'The exception key matched no paragraph in scope. Remove the stale '
              'exception or restore the key.',
        exceptionTargetAmbiguous =>
          'The exception key matched several paragraphs. Put a unique key on '
              'the single truncated label.',
        exceptionTargetClean =>
          'The targeted paragraph no longer truncates. Remove the stale '
              'exception.',
        exceptionTargetNotLaidOut =>
          'The targeted paragraph was not laid out, so the exception could not '
              'be checked.',
        overlappingExceptions =>
          'Several exceptions target the same paragraph. Keep exactly one.',
      };
}

/// A coverage or configuration problem. Contains no paragraph text.
@immutable
class TextIssue {
  /// Creates an issue.
  const TextIssue({required this.code, this.ordinal, this.locator});

  /// What went wrong.
  final TextIssueCode code;

  /// Paragraph ordinal, when the issue concerns one paragraph.
  final int? ordinal;

  /// Paragraph locator or exception target label, when known.
  final String? locator;

  @override
  bool operator ==(Object other) =>
      other is TextIssue &&
      other.code == code &&
      other.ordinal == ordinal &&
      other.locator == locator;

  @override
  int get hashCode => Object.hash(code, ordinal, locator);

  @override
  String toString() => 'TextIssue(${code.name}'
      '${locator == null ? '' : ', $locator'}'
      '${ordinal == null ? '' : ', #$ordinal'})';
}

/// Result of resolving one [TextException]-like rule.
enum ExceptionStatus {
  /// Suppressed exactly one truncated paragraph.
  applied,

  /// See [TextIssueCode.exceptionTargetAbsent].
  targetAbsent,

  /// See [TextIssueCode.exceptionTargetAmbiguous].
  targetAmbiguous,

  /// See [TextIssueCode.exceptionTargetClean].
  targetClean,

  /// See [TextIssueCode.exceptionTargetNotLaidOut].
  targetNotLaidOut,

  /// See [TextIssueCode.overlappingExceptions].
  overlapping,
}

/// What happened to one exception, in input order.
@immutable
class ExceptionOutcome {
  /// Creates an outcome.
  const ExceptionOutcome({
    required this.caseId,
    required this.target,
    required this.reason,
    required this.status,
    this.ordinal,
  });

  /// The exception's case id.
  final String caseId;

  /// The exception's key value.
  final String target;

  /// The exception's reason.
  final String reason;

  /// Resolution result.
  final ExceptionStatus status;

  /// Ordinal of the single matched paragraph, when there was one.
  final int? ordinal;

  @override
  bool operator ==(Object other) =>
      other is ExceptionOutcome &&
      other.caseId == caseId &&
      other.target == target &&
      other.reason == reason &&
      other.status == status &&
      other.ordinal == ordinal;

  @override
  int get hashCode => Object.hash(caseId, target, reason, status, ordinal);

  @override
  String toString() => 'ExceptionOutcome(${status.name}, #$ordinal)';
}
