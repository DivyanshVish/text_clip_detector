import 'package:flutter/widgets.dart';

import '../scan/locator.dart';

/// One named test configuration: logical viewport, linear text scale, locale
/// and text direction.
///
/// The [id] is developer-controlled metadata that appears in test names and
/// reports. Keep it short and free of personal data.
@immutable
class TextCase {
  /// Creates a case. Values are validated when the case is registered or
  /// inspected, not here, so cases can be `const`.
  const TextCase({
    required this.id,
    required this.size,
    this.scale = 1,
    this.locale = const Locale('en'),
    this.direction = TextDirection.ltr,
  });

  /// Unique, nonblank identifier without leading or trailing whitespace.
  final String id;

  /// Logical viewport size. The matrix harness applies it at a device pixel
  /// ratio of 1.
  final Size size;

  /// Linear text scale factor applied through `TextScaler.linear`.
  final double scale;

  /// Locale the fixture is expected to use. Defaults to `Locale('en')`.
  final Locale locale;

  /// Ambient text direction. Defaults to [TextDirection.ltr].
  final TextDirection direction;

  @override
  bool operator ==(Object other) =>
      other is TextCase &&
      other.id == id &&
      other.size == size &&
      other.scale == scale &&
      other.locale == locale &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(id, size, scale, locale, direction);

  @override
  String toString() =>
      'TextCase(${displayLabel(id, 'case')}, ${size.width}×${size.height}, '
      '$scale×, '
      '${locale.toLanguageTag()}, ${direction.name})';
}
