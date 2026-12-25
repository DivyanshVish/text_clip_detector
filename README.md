# text_clip_detector

[![pub package](https://img.shields.io/pub/v/text_clip_detector.svg)](https://pub.dev/packages/text_clip_detector)
[![CI](https://github.com/DivyanshVish/text_clip_detector/actions/workflows/ci.yml/badge.svg)](https://github.com/DivyanshVish/text_clip_detector/actions/workflows/ci.yml)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/DivyanshVish/text_clip_detector/blob/main/LICENSE)

Widget-test checks that tell you which labels lose text when the available space, language or text size changes.

A checkout button can show "Kauf bestä…" in German at 2× text and still look clean in a screenshot. `text_clip_detector` reads the truncation signal Flutter exposes after layout, `RenderParagraph.didExceedMaxLines`, across named cases. It then fails the test with the case, the label's key and a suggested fix.

**What a pass means.** Every inspected paragraph in the supplied cases reported no truncation, or was covered by a reviewed exception. It does not certify that every glyph is visible. See [Limitations](#limitations).

## Install

Add it as a **dev dependency** only. It depends on `flutter_test`.

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  text_clip_detector: ^0.1.0
```

Supported SDKs: Flutter 3.27.4 (Dart 3.6.2) or newer. Run in debug widget tests (`flutter test`).

```dart
import 'package:text_clip_detector/text_clip_detector.dart';
```

## Quick start: a case matrix

`testTextCases` registers one independent `testWidgets` per case, named `suite / id`. Each test:

1. sets the logical viewport at a device pixel ratio of 1,
2. pumps your fixture once,
3. checks that the single `TextAuditBoundary` inherits the case's size, scale, direction and locale,
4. audits that subtree.

```dart
void main() {
  testTextCases(
    'Checkout',
    cases: const [
      TextCase(id: 'regular', size: Size(390, 844)),
      TextCase(id: 'small-large', size: Size(320, 640), scale: 2),
    ],
    build: (scenario) => MaterialApp(
      locale: scenario.locale,
      home: TextAuditBoundary(
        scenario: scenario,
        child: const Scaffold(
          body: Center(child: Text('Confirm', key: ValueKey('confirm'))),
        ),
      ),
    ),
  );
}
```

A failure looks like this:

```text
small-large · 320×640 · 2× · en · LTR · verified boundary
4 paragraphs checked · 1 error · 0 suppressed · 0 issues
paragraphTruncated · confirm #2 · 124×32 · maxLines 1 · ellipsis
  Allow wrapping or increase the available width or height. If the truncation is intentional, add a TextException for this key.
Coverage: laid-out onstage paragraphs only. Ancestor clipping, paint overflow without a truncation signal and custom painting are not checked.
```

Re-run one case with `flutter test --plain-name "Checkout / small-large"`.

### Waiting for a ready state

The harness never calls `pumpAndSettle`. If the screen loads asynchronously, pass `ready`. It runs once after the first pump. Pump a bounded number of frames until a known widget appears:

```dart
ready: (tester, scenario) async {
  for (var i = 0; i < 10; i++) {
    if (find.byKey(const ValueKey('confirm')).evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 16));
  }
  fail('Checkout did not become ready');
},
```

## Inspecting deliberate truncation

`tester.inspectText` returns a report without asserting. Use it to assert on a finding, or with your own view setup. The `scenario` here is metadata you declare; it is not applied to the view.

```dart
testWidgets('the narrow CTA truncates', (tester) async {
  await tester.pumpWidget(const MaterialApp(
    home: Center(child: SizedBox(
      width: 40,
      child: Text('Confirm purchase', key: ValueKey('confirm'),
          maxLines: 1, overflow: TextOverflow.ellipsis),
    )),
  ));

  final report = tester.inspectText(
    scenario: const TextCase(id: 'narrow', size: Size(800, 600)),
    scope: find.byKey(const ValueKey('confirm')), // optional
  );

  expect(report.errors.single.locator, 'confirm');
  expect(report, isNot(hasNoTextClipping()));
});
```

`scope` must match exactly one onstage element. Otherwise `inspectText` throws `StateError`. It never falls back to the whole tree.

## Reviewed exceptions

Full text is the default expectation, including for ellipsis you configured on purpose. To accept one truncated label, give it a unique `ValueKey<String>` and add an exception for one case:

```dart
testTextCases(
  'Watchlist',
  cases: cases,
  build: build,
  exceptions: const [
    TextException(
      caseId: 'small-large',
      target: ValueKey<String>('instrument-name'),
      reason: 'The instrument detail screen shows the full name.',
    ),
  ],
);
```

An exception applies only when its key matches **exactly one** paragraph in scope and that paragraph truncates. The finding and reason stay in `report.suppressed`. Every other outcome fails the test:

| Outcome | Issue code |
|---|---|
| Key matches no paragraph | `exceptionTargetAbsent` |
| Key matches several paragraphs, for example a shared parent key | `exceptionTargetAmbiguous` |
| Paragraph no longer truncates | `exceptionTargetClean` |
| Paragraph awaiting layout | `exceptionTargetNotLaidOut` |
| Two exceptions resolve to one paragraph | `overlappingExceptions` |

A blank key or reason, a duplicate rule, or an unknown `caseId` throws `ArgumentError` before any test is registered.

## Localization and text scale

The harness hands you the whole `TextCase`. Your app configures its own locale, delegates, theme and supported locales:

```dart
build: (scenario) => MaterialApp(
  locale: scenario.locale,
  supportedLocales: const [Locale('en'), Locale('de'), Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (context, child) =>
      TextAuditBoundary(scenario: scenario, child: child!),
  home: const CheckoutPage(),
),
```

If the app falls back to another locale, for example because `supportedLocales` lacks it, the test fails before scanning: `locale is en, expected de`.

- **Scaling is synthetic and linear.** `TextScaler.linear(scale)` matches neither Android's nonlinear font scaling nor iOS Dynamic Type exactly. Confirm critical screens on devices.
- **Overrides below the boundary are not detected.** A `MediaQuery` or `Directionality` placed below `TextAuditBoundary`, such as `MediaQuery.withNoTextScaling`, still changes its own subtree.
- **Fonts.** The default test font, `FlutterTest`, draws every glyph as a 1 em box. To get realistic widths, bundle the real fonts your app ships with, for each script you test, and load them with `FontLoader` in `setUpAll`. This repository's tests use Noto Sans, Noto Sans Arabic and Noto Sans Devanagari; see [test/fonts](test/fonts/README.md).

The [example](example/) runs English, German, Hindi and RTL Arabic at 320×640 and 2× text.

## CI

Run the same suite in CI. Nothing is written to disk and no network is used.

```sh
flutter test
```

Keep deliberately failing demonstrations out of normal test discovery. This repository keeps them in `test_fixtures/` and checks them with `dart run tool/check_isolation.dart`.

## Limitations

v0.1 only reports what Flutter's paragraph layout reports. These are **not** detected:

| Scenario | Why |
|---|---|
| A complete paragraph cropped by an ancestor `ClipRect`, card or fixed-size box | The paragraph itself did not truncate. Advisory geometry checks are planned for v0.5. |
| `softWrap: false` overflow without `maxLines` | No truncation signal |
| A height-constrained box clipping lines without `maxLines` | No truncation signal |
| `CustomPainter` text, SVG text, platform views | Not a `RenderParagraph` |
| `TextField` / `EditableText` content | Editable values are skipped by design |
| Lazy list items not built or outside the viewport | Not onstage. Scroll and audit again. |

Also note:

- Onstage does not mean visible. Paragraphs below the fold of a `SingleChildScrollView` are inspected and are not flagged for their position.
- Results are not accessibility certification. Combine them with Flutter's [accessibility testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing) and device review.
- Profile and release mode are not supported. `inspectText` throws `StateError` without asserts.

## Privacy

Reports and messages contain case ids, short identifier-like keys, ordinals, sizes and codes. They never contain paragraph text, editable values, widget dumps or object addresses. Keys outside `[A-Za-z][A-Za-z0-9_.-]{0,47}` are shown as `#ordinal`. Keys, case ids and exception reasons are your metadata, so keep personal data out of them. The package does no telemetry, file writes or network calls.

## Troubleshooting

| Message | Fix |
|---|---|
| `noEligibleParagraphs` | The scope had no laid-out text. Wait for a ready state with `ready`, or check the scope. |
| `paragraphNotLaidOut` | Pump a complete frame before auditing. |
| `No onstage TextAuditBoundary found` | Wrap the audited content in `TextAuditBoundary(scenario: scenario, child: ...)` below `MaterialApp`. |
| `Found 2 onstage TextAuditBoundary widgets` | Use exactly one boundary per case. |
| `locale is en, expected de` | Set `locale: scenario.locale` and add the locale to `supportedLocales` with matching delegates. |
| `logical size is …, expected …` | Don't change `tester.view` inside `build` or `ready`. |
| `The scope finder matched 2 onstage elements` | Narrow the finder, for example with a unique key. |
| `requires debug widget tests` | Run with `flutter test` in debug mode. |
| Different widths on CI and locally | Bundle and load the same fonts everywhere. |

## Contributing

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test example tool test_fixtures benchmark
flutter analyze
flutter test
dart run tool/check_isolation.dart
(cd example && flutter pub get && flutter test)
flutter test benchmark/scan_benchmark_test.dart   # timing, not a gate
```

Record behavior changes to detection, suppression or defaults in [CHANGELOG.md](CHANGELOG.md).

## License

BSD 3-Clause. See [LICENSE](LICENSE). Fixture fonts are under the SIL Open Font License 1.1.
