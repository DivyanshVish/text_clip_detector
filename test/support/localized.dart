import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:text_clip_detector/text_clip_detector.dart';

/// Real translations used by localized fixtures.
const confirmPurchase = {
  'en': 'Confirm purchase',
  'de': 'Kauf bestätigen',
  'hi': 'खरीदारी की पुष्टि करें',
  'ar': 'تأكيد الشراء',
};

/// Supported fixture locales.
const fixtureLocales = [Locale('en'), Locale('de'), Locale('hi'), Locale('ar')];

/// Theme using the bundled fixture fonts.
final fixtureTheme = ThemeData(
  fontFamily: 'NotoSans',
  fontFamilyFallback: const ['NotoSansArabic', 'NotoSansDevanagari'],
);

/// A localized app hosting [child] in a [TextAuditBoundary].
Widget localizedApp(
  TextCase scenario,
  Widget Function(BuildContext context) child, {
  List<Locale> supportedLocales = fixtureLocales,
}) =>
    MaterialApp(
      theme: fixtureTheme,
      locale: scenario.locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, navigator) =>
          TextAuditBoundary(scenario: scenario, child: navigator!),
      home: Scaffold(body: Builder(builder: child)),
    );

/// The confirm label for the ambient locale.
String confirmFor(BuildContext context) =>
    confirmPurchase[Localizations.localeOf(context).languageCode]!;
