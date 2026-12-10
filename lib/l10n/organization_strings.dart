import 'dart:ui';

class OrganizationStrings {
  const OrganizationStrings(this.locale);
  final Locale locale;
  bool get en => locale.languageCode == 'en';
  String get title => en ? 'My organizations' : 'Mes organisations';
  String get subtitle => en
      ? 'Create or view organizations'
      : 'Créer ou consulter vos organisations';
  String get empty => en
      ? 'You do not have any organizations yet.'
      : 'Vous n’avez pas encore d’organisation.';
  String get create => en ? 'Create an organization' : 'Créer une organisation';
  String get name => en ? 'Organization name' : 'Nom de l’organisation';
  String get type => en ? 'Organization type' : 'Type d’organisation';
  String get requiredName => en
      ? 'Enter a name (200 characters maximum).'
      : 'Saisissez un nom (200 caractères maximum).';
  String get save => en ? 'Create' : 'Créer';
  String get refresh => en ? 'Refresh' : 'Actualiser';
  String get more => en ? 'Load more' : 'Afficher la suite';
  String get genericError => en
      ? 'Unable to load or save. Check your connection and try again.'
      : 'Impossible de charger ou d’enregistrer. Vérifiez votre connexion et réessayez.';
  String get sessionError =>
      en ? 'Please sign in again.' : 'Reconnectez-vous pour continuer.';
  String get uncertain => en
      ? 'The result is unknown. Refresh and check the full list before attempting to create it again.'
      : 'Le résultat est inconnu. Actualisez et vérifiez toute la liste avant de tenter une nouvelle création.';
  String get checked => en ? 'I checked the list' : 'J’ai vérifié la liste';
  String get pending => en
      ? 'Organization tools are being rolled out; personal messages remain available.'
      : 'Les outils organisation sont en cours de déploiement ; vos messages personnels restent disponibles.';
  String labelForType(String type) {
    switch (type) {
      case 'school':
        return en ? 'School' : 'École';
      case 'association':
        return en ? 'Association' : 'Association';
      case 'worship':
        return en ? 'Place of worship' : 'Lieu de culte';
      case 'business':
        return en ? 'Business' : 'Commerce';
      case 'ngo':
        return en ? 'NGO' : 'ONG';
      case 'other':
        return en ? 'Other' : 'Autre';
      default:
        return type;
    }
  }
}
