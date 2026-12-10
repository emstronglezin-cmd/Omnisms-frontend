import 'dart:ui' show Locale;

class OrgComposerStrings {
  const OrgComposerStrings(this.locale);
  final Locale locale;
  bool get _en => locale.languageCode == 'en';
  String get messageLabel => _en ? 'Message' : 'Message';
  String get previewNote => _en
      ? 'Preview of the text as written. Personalized messages may use a different number of segments; check the server estimate before sending.'
      : 'Aperçu du texte saisi. Les messages personnalisés peuvent compter un nombre différent de segments : vérifiez l’estimation du serveur avant l’envoi.';
  String count(int characters, String encoding, int segments) => _en
      ? '$characters characters · $encoding · $segments SMS'
      : '$characters caractères · $encoding · $segments SMS';
  String warning(int segments) => _en
      ? 'This message counts as $segments SMS per person.'
      : 'Ce message compte pour $segments SMS par personne.';
}
