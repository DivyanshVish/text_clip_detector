import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() => runApp(const ExampleApp());

/// Locales the example ships translations for.
const supportedLocales = [
  Locale('en'),
  Locale('de'),
  Locale('hi'),
  Locale('ar'),
];

/// Minimal hand-written translations. A real app would use gen_l10n.
const _strings = {
  'en': {
    'title': 'Order summary',
    'confirm': 'Confirm purchase',
    'instrument': 'Hindustan Aeronautics Limited Equity Shares',
  },
  'de': {
    'title': 'Bestellübersicht',
    'confirm': 'Kauf bestätigen',
    'instrument': 'Hindustan Aeronautics Limited Stammaktien',
  },
  'hi': {
    'title': 'ऑर्डर सारांश',
    'confirm': 'खरीदारी की पुष्टि करें',
    'instrument': 'हिंदुस्तान एरोनॉटिक्स लिमिटेड इक्विटी शेयर',
  },
  'ar': {
    'title': 'ملخص الطلب',
    'confirm': 'تأكيد الشراء',
    'instrument': 'أسهم هندوستان للملاحة الجوية المحدودة',
  },
};

/// Looks up a translated string for the ambient locale.
String tr(BuildContext context, String key) =>
    _strings[Localizations.localeOf(context).languageCode]![key]!;

/// Theme used by the app and by its tests.
ThemeData exampleTheme() => ThemeData(
      fontFamily: 'NotoSans',
      fontFamilyFallback: const ['NotoSansArabic', 'NotoSansDevanagari'],
    );

/// The example app.
class ExampleApp extends StatelessWidget {
  /// Creates the app. [locale] and [builder] let tests inject a case.
  const ExampleApp({super.key, this.locale, this.builder});

  /// Forced locale, or null for the platform locale.
  final Locale? locale;

  /// Wraps the navigator, for example with a TextAuditBoundary in tests.
  final TransitionBuilder? builder;

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: exampleTheme(),
        locale: locale,
        supportedLocales: supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: builder,
        home: const CheckoutPage(),
      );
}

/// Order confirmation with a call to action and a watchlist row.
class CheckoutPage extends StatelessWidget {
  /// Creates the checkout page.
  const CheckoutPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr(context, 'title'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              // Deliberately ellipsized; the detail screen shows the full name.
              title: Text(
                tr(context, 'instrument'),
                key: const ValueKey<String>('instrument-name'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Text('₹4,210.55'),
            ),
            const SizedBox(height: 24),
            // Good layout: the label may wrap instead of truncating.
            FilledButton(
              onPressed: () {},
              child: Text(
                tr(context, 'confirm'),
                key: const ValueKey<String>('confirm'),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
}
