import 'package:flutter/rendering.dart';

/// Read-only view of the paragraph properties the scanner uses.
///
/// Separates the decision in [classifyParagraph] from the render adapter so
/// unavailable layout states can be tested with a fake.
abstract interface class ParagraphProbe {
  /// Whether the render object is attached to a pipeline owner.
  bool get attached;

  /// Whether the box has a size from a previous layout.
  bool get hasSize;

  /// Whether layout is pending. Only read with asserts enabled.
  bool get debugNeedsLayout;

  /// Laid-out size. Read only after the guards pass.
  Size get size;

  /// Post-layout truncation signal. Read only after the guards pass.
  bool get didExceedMaxLines;

  /// Overflow mode.
  TextOverflow get overflow;

  /// Maximum line count, when set.
  int? get maxLines;
}

/// [ParagraphProbe] over a real [RenderParagraph].
class RenderParagraphProbe implements ParagraphProbe {
  /// Wraps [paragraph].
  const RenderParagraphProbe(this.paragraph);

  /// The wrapped paragraph.
  final RenderParagraph paragraph;

  @override
  bool get attached => paragraph.attached;

  @override
  bool get hasSize => paragraph.hasSize;

  @override
  bool get debugNeedsLayout => paragraph.debugNeedsLayout;

  @override
  Size get size => paragraph.size;

  @override
  bool get didExceedMaxLines => paragraph.didExceedMaxLines;

  @override
  TextOverflow get overflow => paragraph.overflow;

  @override
  int? get maxLines => paragraph.maxLines;
}

/// Why a paragraph could not be measured.
enum NotLaidOutReason {
  /// Not attached to a pipeline owner.
  detached,

  /// Layout pending.
  needsLayout,

  /// Never sized.
  noSize,
}

/// Outcome of probing one paragraph.
sealed class ParagraphState {
  const ParagraphState();
}

/// The paragraph could not be measured. No layout-dependent property was
/// read.
final class NotLaidOut extends ParagraphState {
  /// Creates a not-laid-out state.
  const NotLaidOut(this.reason);

  /// Why.
  final NotLaidOutReason reason;
}

/// The paragraph was measured after layout.
final class Measured extends ParagraphState {
  /// Creates a measured state.
  const Measured({
    required this.size,
    required this.overflow,
    required this.maxLines,
    required this.truncated,
  });

  /// Laid-out size.
  final Size size;

  /// Overflow mode.
  final TextOverflow overflow;

  /// Maximum line count, when set.
  final int? maxLines;

  /// Value of `didExceedMaxLines`, read exactly once.
  final bool truncated;
}

/// Decides whether [probe] can be measured and, if so, reads each
/// layout-dependent property exactly once.
///
/// Guards run in order: attached, layout pending (asserts only), sized.
ParagraphState classifyParagraph(ParagraphProbe probe) {
  if (!probe.attached) return const NotLaidOut(NotLaidOutReason.detached);
  var needsLayout = false;
  assert(() {
    needsLayout = probe.debugNeedsLayout;
    return true;
  }());
  if (needsLayout) return const NotLaidOut(NotLaidOutReason.needsLayout);
  if (!probe.hasSize) return const NotLaidOut(NotLaidOutReason.noSize);
  return Measured(
    size: probe.size,
    overflow: probe.overflow,
    maxLines: probe.maxLines,
    truncated: probe.didExceedMaxLines,
  );
}
