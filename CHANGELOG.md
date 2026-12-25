# Changelog

All notable changes to detection, suppression and defaults are recorded here. The project follows [semantic versioning](https://semver.org).

## 0.1.0 · unreleased

First release candidate. Not yet published.

### Detection

- Inspects onstage, laid-out `RenderParagraph`s created by `Text`, `Text.rich` and `RichText`.
- Reports `paragraphTruncated` when `RenderParagraph.didExceedMaxLines` is true after layout, including deliberately configured ellipsis.
- Does not flag a paragraph for its size, scroll position or viewport position.
- Not detected: ancestor clipping of a complete paragraph, horizontal paint overflow without `maxLines`, height clipping without `maxLines`, custom painting and editable text.

### API

- `TextCase`, `testTextCases`, `TextAuditBoundary`.
- `WidgetTester.inspectText` (extension `TextClipInspection`), which returns a `TextAuditReport` without asserting.
- `hasNoTextClipping()` matcher.
- `TextException` for one reviewed, exact-key, single-case exception.
- Result types: `TextFinding`, `TextIssue`, `ExceptionOutcome` and their enums.

### Defaults

- Full text is expected. There is no global ellipsis exemption.
- An empty scan, a paragraph awaiting layout, or a stale, ambiguous or overlapping exception fails the matcher.
- Diagnostics contain safe keys and ordinals only, never paragraph text.

### Compatibility

- Flutter 3.27.4 / Dart 3.6.2 (floor) through Flutter 3.47.9 / Dart 3.13.7, verified locally on macOS. Requires debug-mode widget tests.
