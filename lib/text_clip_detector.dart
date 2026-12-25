/// Widget-test checks for paragraphs that lose text after layout.
///
/// This is the only supported import. Everything under `lib/src` is private
/// to the package and may change without notice.
///
/// Add the package under `dev_dependencies`. It depends on `flutter_test` and
/// must not be imported from application code.
///
/// Coverage in v0.1: onstage, laid-out `RenderParagraph`s (`Text`,
/// `Text.rich`, `RichText`) that report `didExceedMaxLines`. Ancestor
/// clipping, paint overflow without a truncation signal, editable text and
/// custom painting are not checked. Passing does not certify that every
/// glyph is visible.
library;

export 'src/harness/boundary.dart' show TextAuditBoundary;
export 'src/harness/inspect.dart' show TextClipInspection;
export 'src/harness/register.dart'
    show TextCaseBuilder, TextCaseReady, testTextCases;
export 'src/model/findings.dart'
    show
        ConfigurationSource,
        ExceptionOutcome,
        ExceptionStatus,
        FindingDisposition,
        TextFinding,
        TextIssue,
        TextIssueCode,
        TextRule;
export 'src/model/report.dart' show TextAuditReport;
export 'src/model/text_case.dart' show TextCase;
export 'src/model/text_exception.dart' show TextException;
export 'src/reporting/matcher.dart' show hasNoTextClipping;
