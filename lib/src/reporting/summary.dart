import 'package:flutter/widgets.dart';

import '../model/findings.dart';
import '../model/report.dart';
import '../scan/locator.dart';

/// Default number of detailed blocking entries in a summary.
const int defaultDetailLimit = 10;

/// Coverage statement appended to every summary.
const String coverageNote =
    'Coverage: laid-out onstage paragraphs only. Ancestor clipping, paint '
    'overflow without a truncation signal and custom painting are not '
    'checked.';

String _num(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1);
}

String _size(Size size) => '${_num(size.width)}×${_num(size.height)}';

String _plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : (many ?? '${one}s')}';

/// Deterministic multi-line summary of [report]. Contains no paragraph text.
///
/// Lists blocking issues, then unsuppressed findings, in report order, up to
/// [limit] detailed entries, followed by the number omitted.
String describeReport(
  TextAuditReport report, {
  int limit = defaultDetailLimit,
}) {
  final s = report.scenario;
  final source = switch (report.configurationSource) {
    ConfigurationSource.declared => 'declared metadata',
    ConfigurationSource.verifiedBoundary => 'verified boundary',
  };
  final lines = <String>[
    '${displayLabel(s.id, 'case')} · ${_size(s.size)} · ${_num(s.scale)}× · '
        '${s.locale.toLanguageTag()} · '
        '${s.direction == TextDirection.rtl ? 'RTL' : 'LTR'} · $source',
    '${_plural(report.inspectedCount, 'paragraph')} checked · '
        '${_plural(report.errors.length, 'error')} · '
        '${report.suppressed.length} suppressed · '
        '${_plural(report.issues.length, 'issue')}',
  ];

  final entries = <String>[
    for (final issue in report.issues) _issueEntry(issue),
    for (final finding in report.errors) _findingEntry(finding),
  ];
  lines.addAll(entries.take(limit));
  if (entries.length > limit) {
    lines.add(
      '… ${entries.length - limit} more blocking '
      '${entries.length - limit == 1 ? 'entry' : 'entries'} not shown '
      '(${entries.length} total).',
    );
  }
  lines.add(coverageNote);
  return lines.join('\n');
}

String _issueEntry(TextIssue issue) {
  final where = [
    if (issue.locator != null) issue.locator!,
    if (issue.ordinal != null && issue.locator != '#${issue.ordinal}')
      '#${issue.ordinal}',
  ].join(' ');
  return '${issue.code.name}${where.isEmpty ? '' : ' · $where'}\n'
      '  ${issue.code.explanation}';
}

String _findingEntry(TextFinding finding) {
  final where = finding.locator == '#${finding.ordinal}'
      ? finding.locator
      : '${finding.locator} #${finding.ordinal}';
  final head = [
    finding.rule.name,
    where,
    _size(finding.size),
    if (finding.maxLines != null) 'maxLines ${finding.maxLines}',
    finding.overflow.name,
  ].join(' · ');
  return '$head\n  ${finding.hint}';
}
