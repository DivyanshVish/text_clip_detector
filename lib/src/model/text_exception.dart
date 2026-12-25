import 'package:flutter/foundation.dart';

import '../scan/locator.dart';

/// A reviewed exception for one deliberately truncated paragraph.
///
/// It applies only when [target] resolves to exactly one inspected paragraph
/// in the case named [caseId] and that paragraph reports truncation. Every
/// other outcome is a blocking configuration issue, so a stale or ambiguous
/// exception never passes silently.
///
/// [target] and [reason] are developer-controlled metadata that appear in
/// reports. Keep them free of personal data. Key values matching
/// `^[A-Za-z][A-Za-z0-9_.-]{0,47}$` are printed verbatim in messages; other
/// values are replaced by a placeholder.
@immutable
class TextException {
  /// Creates an exception. Values are validated when it is used.
  const TextException({
    required this.caseId,
    required this.target,
    required this.reason,
  });

  /// Id of the single case this exception applies to.
  final String caseId;

  /// Key on the truncated paragraph or one of its ancestors inside the
  /// audited scope. It must identify exactly one paragraph.
  final ValueKey<String> target;

  /// Why the truncation is acceptable, for example where the full text is
  /// available instead.
  final String reason;

  @override
  bool operator ==(Object other) =>
      other is TextException &&
      other.caseId == caseId &&
      other.target == target &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(caseId, target, reason);

  @override
  String toString() => 'TextException(${displayLabel(caseId, 'case')}, '
      '${displayLabel(target.value, 'target')})';
}
