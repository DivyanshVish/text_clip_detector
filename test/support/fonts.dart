import 'dart:io';

import 'package:flutter/services.dart';

/// Fixture font families bundled under `test/fonts` (SIL OFL 1.1).
const fixtureFonts = {
  'NotoSans': 'NotoSans.ttf',
  'NotoSansArabic': 'NotoSansArabic.ttf',
  'NotoSansDevanagari': 'NotoSansDevanagari.ttf',
};

/// Loads the fixture fonts from [directory]. Call from `setUpAll`, outside
/// any timing.
Future<void> loadFixtureFonts({String directory = 'test/fonts'}) async {
  for (final MapEntry(key: family, value: file) in fixtureFonts.entries) {
    final bytes = File('$directory/$file').readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}
