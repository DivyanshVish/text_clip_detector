// Task 2.1 · Case validation and registration order (R2.1, R2.2).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/src/harness/register.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

Widget _build(TextCase scenario) => const SizedBox.shrink();

/// Registers through a recording fake so no real test is declared.
List<String> _register(String suite, List<TextCase> cases) {
  final names = <String>[];
  registerTextCases(
    suite,
    cases: cases,
    build: _build,
    register: (description, body) => names.add(description),
  );
  return names;
}

const _ok = TextCase(id: 'ok', size: Size(320, 640));

void main() {
  group('rejects invalid input before registering any test', () {
    final invalid = <String, List<TextCase>>{
      'empty list': const [],
      'blank id': const [TextCase(id: '', size: Size(320, 640))],
      'whitespace-only id': const [TextCase(id: '   ', size: Size(320, 640))],
      'leading whitespace': const [TextCase(id: ' a', size: Size(320, 640))],
      'trailing whitespace': const [TextCase(id: 'a\n', size: Size(320, 640))],
      'duplicate ids': const [_ok, TextCase(id: 'ok', size: Size(390, 844))],
      'zero width': const [TextCase(id: 'a', size: Size(0, 640))],
      'zero height': const [TextCase(id: 'a', size: Size(320, 0))],
      'negative width': const [TextCase(id: 'a', size: Size(-1, 640))],
      'NaN height': const [TextCase(id: 'a', size: Size(320, double.nan))],
      'infinite width': const [
        TextCase(id: 'a', size: Size(double.infinity, 640)),
      ],
      'zero scale': const [TextCase(id: 'a', size: Size(320, 640), scale: 0)],
      'negative scale': const [
        TextCase(id: 'a', size: Size(320, 640), scale: -2),
      ],
      'NaN scale': const [
        TextCase(id: 'a', size: Size(320, 640), scale: double.nan),
      ],
      'infinite scale': const [
        TextCase(id: 'a', size: Size(320, 640), scale: double.infinity),
      ],
    };

    for (final MapEntry(key: label, value: cases) in invalid.entries) {
      test(label, () {
        final names = <String>[];
        // A valid case first proves validation runs over the whole list
        // before the first registration.
        final withValidFirst =
            cases.isEmpty || cases.first.id == 'ok' ? cases : [_ok, ...cases];
        expect(
          () => registerTextCases(
            'Suite',
            cases: withValidFirst,
            build: _build,
            register: (description, body) => names.add(description),
          ),
          throwsArgumentError,
        );
        expect(names, isEmpty);
      });
    }

    for (final suite in ['', '  ', ' Suite', 'Suite ']) {
      test('suite name ${suite.isEmpty ? '(empty)' : '"$suite"'}', () {
        expect(() => _register(suite, const [_ok]), throwsArgumentError);
      });
    }

    test('public testTextCases validates before calling testWidgets', () {
      // Calling testWidgets inside a running test throws a StateError, so an
      // ArgumentError here proves validation happened first.
      expect(
        () => testTextCases('Suite', cases: const [], build: _build),
        throwsArgumentError,
      );
    });
  });

  group('registration', () {
    test('registers one named test per case in input order', () {
      final names = _register('Checkout', const [
        TextCase(id: 'regular', size: Size(390, 844)),
        TextCase(id: 'small-large', size: Size(320, 640), scale: 2),
        TextCase(id: 'a-rtl', size: Size(390, 844)),
      ]);
      expect(names, [
        'Checkout / regular',
        'Checkout / small-large',
        'Checkout / a-rtl',
      ]);
    });

    test('snapshots the case list at registration time', () {
      final cases = [_ok];
      final names = <String>[];
      registerTextCases(
        'Suite',
        cases: cases,
        build: _build,
        register: (description, body) => names.add(description),
      );
      cases.add(const TextCase(id: 'late', size: Size(1, 1)));
      expect(names, ['Suite / ok']);
    });
  });

  group('TextCase', () {
    test('defaults', () {
      expect(_ok.scale, 1);
      expect(_ok.locale, const Locale('en'));
      expect(_ok.direction, TextDirection.ltr);
    });

    test('value equality', () {
      expect(
        const TextCase(id: 'ok', size: Size(320, 640)),
        equals(const TextCase(id: 'ok', size: Size(320.0, 640.0), scale: 1)),
      );
      expect(
        _ok,
        isNot(const TextCase(id: 'ok', size: Size(320, 640), scale: 2)),
      );
      expect(
        _ok.hashCode,
        const TextCase(id: 'ok', size: Size(320, 640)).hashCode,
      );
    });
  });
}
