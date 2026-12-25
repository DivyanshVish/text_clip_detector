// Task 10.2 · Scan-only benchmark (R10.3). Not part of default discovery.
//
//   flutter test benchmark/scan_benchmark_test.dart
//
// Times synchronous inspectText calls only. Pumping and font loading happen
// before the timed region. Timing is a review signal, not a gate.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

const _paragraphs = 500;
const _warmups = 5;
const _samples = 30;

void main() {
  testWidgets('inspectText over $_paragraphs laid-out paragraphs', (
    tester,
  ) async {
    const scenario = TextCase(id: 'bench', size: Size(800, 600));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SingleChildScrollView(
          child: Column(
            children: [
              for (var i = 0; i < _paragraphs; i++)
                SizedBox(
                  width: i.isEven ? 400 : 40,
                  child: Text(
                    'Label $i',
                    key: ValueKey<String>('p$i'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    for (var i = 0; i < _warmups; i++) {
      tester.inspectText(scenario: scenario);
    }
    final micros = <int>[];
    late TextAuditReport report;
    for (var i = 0; i < _samples; i++) {
      final watch = Stopwatch()..start();
      report = tester.inspectText(scenario: scenario);
      watch.stop();
      micros.add(watch.elapsedMicroseconds);
    }
    expect(report.inspectedCount, _paragraphs);

    // Scoped scans use the same path as testTextCases (marker subtree).
    final scope = find.byType(Column);
    for (var i = 0; i < _warmups; i++) {
      tester.inspectText(scenario: scenario, scope: scope);
    }
    final scopedMicros = <int>[];
    for (var i = 0; i < _samples; i++) {
      final watch = Stopwatch()..start();
      final scoped = tester.inspectText(scenario: scenario, scope: scope);
      watch.stop();
      scopedMicros.add(watch.elapsedMicroseconds);
      expect(scoped.inspectedCount, _paragraphs);
    }

    String ms(num us) => (us / 1000).toStringAsFixed(2);
    String stats(List<int> values) {
      final sorted = [...values]..sort();
      final median = (sorted[(_samples - 1) ~/ 2] + sorted[_samples ~/ 2]) / 2;
      final p95 = sorted[(0.95 * _samples).ceil() - 1];
      return 'median=${ms(median)}ms p95=${ms(p95)}ms '
          'min=${ms(sorted.first)}ms max=${ms(sorted.last)}ms';
    }

    // ignore: avoid_print
    print(
      [
        'BENCHMARK inspected=${report.inspectedCount} '
            'findings=${report.findings.length} warmups=$_warmups '
            'samples=$_samples',
        'unscoped ${stats(micros)}',
        'scoped   ${stats(scopedMicros)}',
        'dart=${Platform.version.split(' ').first} '
            'os=${Platform.operatingSystem} '
            '${Platform.operatingSystemVersion} '
            'cpus=${Platform.numberOfProcessors} mode=debug(JIT)',
        'unscopedSamplesUs=${micros.join(',')}',
        'scopedSamplesUs=${scopedMicros.join(',')}',
      ].join('\n'),
    );
  });
}
