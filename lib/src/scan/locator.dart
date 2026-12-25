final _safeIdentifier = RegExp(r'^[A-Za-z][A-Za-z0-9_.\-]{0,47}$');

/// Whether [value] is a short identifier-like string that is safe to print.
///
/// Keys and ids are developer metadata, but a key could still hold user
/// content, so anything else is replaced in diagnostics.
bool isSafeIdentifier(String value) => _safeIdentifier.hasMatch(value);

/// Returns [value] if it is safe to print, otherwise a placeholder naming
/// [kind].
String displayLabel(String value, String kind) =>
    isSafeIdentifier(value) ? value : '<unprintable $kind>';

/// Display locator for a paragraph: the closest safe `ValueKey<String>` in
/// [keys] (nearest first), or `#ordinal` when none is safe.
String locatorFor(List<String> keys, int ordinal) {
  for (final key in keys) {
    if (isSafeIdentifier(key)) return key;
  }
  return '#$ordinal';
}
