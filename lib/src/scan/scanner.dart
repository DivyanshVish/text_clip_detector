import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'locator.dart';
import 'probe.dart';

/// One candidate paragraph. Holds no tree references.
class ParagraphRecord {
  /// Creates a record.
  const ParagraphRecord({
    required this.ordinal,
    required this.keys,
    required this.locator,
    required this.state,
  });

  /// 1-based traversal position among candidates.
  final int ordinal;

  /// Distinct `ValueKey<String>` values from the paragraph up to the scope
  /// root, nearest first.
  final List<String> keys;

  /// Display locator.
  final String locator;

  /// Probe outcome.
  final ParagraphState state;
}

bool _ownsParagraph(Element element) =>
    element is RenderObjectElement && element.renderObject is RenderParagraph;

/// Onstage elements owning a [RenderParagraph], in traversal order.
///
/// With a [root], only the root and its onstage descendants are walked, in
/// one pass.
List<Element> paragraphElements(Element? root) {
  if (root == null) {
    return find
        .byElementPredicate(_ownsParagraph)
        .evaluate()
        .toList(growable: false);
  }
  // collectAllElementsFrom yields descendants only, so add the root first.
  return [
    if (_ownsParagraph(root)) root,
    ...collectAllElementsFrom(root, skipOffstage: true).where(_ownsParagraph),
  ];
}

List<String> _keyAncestry(Element element, Element? root) {
  final keys = <String>[];
  void add(Element candidate) {
    final key = candidate.widget.key;
    if (key is ValueKey<String> && !keys.contains(key.value)) {
      keys.add(key.value);
    }
  }

  add(element);
  if (!identical(element, root)) {
    element.visitAncestorElements((ancestor) {
      add(ancestor);
      return !identical(ancestor, root);
    });
  }
  return keys;
}

/// Probes every onstage paragraph under [root] (or the whole tree) once.
///
/// Render objects are deduplicated by identity. Temporary references are
/// dropped when this returns.
List<ParagraphRecord> scanParagraphs(Element? root) {
  final seen = Set<RenderObject>.identity();
  final records = <ParagraphRecord>[];
  for (final element in paragraphElements(root)) {
    final paragraph =
        (element as RenderObjectElement).renderObject as RenderParagraph;
    if (!seen.add(paragraph)) continue;
    final ordinal = records.length + 1;
    final keys = _keyAncestry(element, root);
    records.add(
      ParagraphRecord(
        ordinal: ordinal,
        keys: List.unmodifiable(keys),
        locator: locatorFor(keys, ordinal),
        state: classifyParagraph(RenderParagraphProbe(paragraph)),
      ),
    );
  }
  return records;
}
