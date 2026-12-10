import 'dart:ui' show Locale;

/// Textes du repositionnement ; les autres écrans conservent leurs libellés.
abstract final class RepositionnementStrings {
  static String promesse(Locale locale) => locale.languageCode == 'en'
      ? 'Reach everyone. Even without internet.'
      : 'Prévenez tout le monde. Même sans internet.';
}
