# Fixture fonts

Bundled so text metrics are identical on every machine. Loaded with `FontLoader` in `setUpAll`; see `test/support/fonts.dart`.

| File | Family | Version | Scripts covered in fixtures | License |
|---|---|---|---|---|
| NotoSans.ttf | NotoSans | 2.015 | Latin (English, German) | [OFL-NotoSans.txt](OFL-NotoSans.txt) |
| NotoSansArabic.ttf | NotoSansArabic | 2.012 | Arabic | [OFL-NotoSansArabic.txt](OFL-NotoSansArabic.txt) |
| NotoSansDevanagari.ttf | NotoSansDevanagari | 2.007 | Devanagari (Hindi) | [OFL-NotoSansDevanagari.txt](OFL-NotoSansDevanagari.txt) |

Source: [github.com/google/fonts](https://github.com/google/fonts) `ofl/` directory, variable font files, downloaded 2025-12-25. Copyright the Noto Project Authors, licensed under the SIL Open Font License 1.1.

Checksums are pinned in [SHA256SUMS](SHA256SUMS). Verify with `shasum -a 256 -c SHA256SUMS` from this directory. Unit tests that do not load these fonts use the `FlutterTest` font, where every glyph advance is exactly 1 em.
