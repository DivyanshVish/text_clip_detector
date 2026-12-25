import '../model/text_case.dart';

/// Throws [ArgumentError] unless [value] is nonblank with no leading or
/// trailing whitespace.
void validateIdentifier(String value, String name) {
  if (value.trim().isEmpty) {
    throw ArgumentError('must not be blank', name);
  }
  if (value.trim() != value) {
    throw ArgumentError('must not have leading or trailing whitespace', name);
  }
}

bool _isPositiveFinite(double value) => value.isFinite && value > 0;

/// Throws [ArgumentError] if [scenario] has an invalid id, size or scale.
void validateTextCase(TextCase scenario, [String name = 'scenario']) {
  validateIdentifier(scenario.id, '$name.id');
  final size = scenario.size;
  if (!_isPositiveFinite(size.width) || !_isPositiveFinite(size.height)) {
    throw ArgumentError.value(
      size,
      '$name.size',
      'width and height must be finite and greater than zero',
    );
  }
  if (!_isPositiveFinite(scenario.scale)) {
    throw ArgumentError.value(
      scenario.scale,
      '$name.scale',
      'must be finite and greater than zero',
    );
  }
}

/// Validates the whole list and returns an unmodifiable snapshot.
///
/// Throws [ArgumentError] for an empty list, any invalid case or duplicate
/// ids.
List<TextCase> validateCases(List<TextCase> cases) {
  final snapshot = List<TextCase>.unmodifiable(cases);
  if (snapshot.isEmpty) {
    throw ArgumentError.value(cases, 'cases', 'must not be empty');
  }
  final seen = <String>{};
  for (var i = 0; i < snapshot.length; i++) {
    final scenario = snapshot[i];
    validateTextCase(scenario, 'cases[$i]');
    if (!seen.add(scenario.id)) {
      throw ArgumentError('duplicates an earlier case id', 'cases[$i].id');
    }
  }
  return snapshot;
}
