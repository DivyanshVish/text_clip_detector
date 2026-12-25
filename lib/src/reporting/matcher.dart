import 'package:flutter_test/flutter_test.dart';

import '../model/report.dart';
import 'summary.dart';

/// Matches a `TextAuditReport` that passed: at least one paragraph
/// inspected, no coverage issues, no stale, ambiguous or overlapping
/// exceptions and no unsuppressed findings.
///
/// The failure message lists the case, counts and up to ten blocking
/// entries with suggested fixes. It never includes paragraph text.
Matcher hasNoTextClipping() => const _HasNoTextClipping();

class _HasNoTextClipping extends Matcher {
  const _HasNoTextClipping();

  @override
  bool matches(Object? item, Map<dynamic, dynamic> matchState) =>
      item is TextAuditReport && item.passed;

  @override
  Description describe(Description description) => description.add(
        'a TextAuditReport with complete coverage, valid exceptions and no '
        'unsuppressed truncation',
      );

  @override
  Description describeMismatch(
    Object? item,
    Description mismatchDescription,
    Map<dynamic, dynamic> matchState,
    bool verbose,
  ) {
    if (item is! TextAuditReport) {
      return mismatchDescription.add('is not a TextAuditReport');
    }
    return mismatchDescription.add('\n${describeReport(item)}');
  }
}
