import 'dart:ui' show Locale;

/// Contenu de la politique de confidentialité, séparé de la mise en page.
///
/// Structure volontairement internationalisable : [PrivacyContent] décrit la
/// page, chaque langue fournit sa propre implémentation ([PrivacyContentFr]).
/// Ajouter une langue = ajouter une classe + un `case` dans
/// [privacyContentFor].
///
/// RÈGLE DE RÉDACTION (respectée ci-dessous) :
///   - seules des informations VÉRIFIABLES dans le code sont affirmées ;
///   - tout ce qui relève de l'identité légale ou d'un engagement juridique
///     est un emplacement explicite `PrivacyBlockKind.placeholder`, jamais
///     une invention (pas d'e-mail, pas de raison sociale, pas de durée de
///     conservation fantaisiste, pas de chiffrement de bout en bout).
abstract class PrivacyContent {
  /// Date de dernière mise à jour, affichée en haut de page.
  String get updatedOn;

  List<PrivacySection> get sections;
}

/// Type de bloc : influe uniquement sur le rendu.
enum PrivacyBlockKind {
  /// Paragraphe courant.
  paragraph,

  /// Liste à puces.
  bullets,

  /// Encadré d'information (ton neutre).
  note,

  /// Emplacement À COMPLÉTER par l'éditeur avant publication.
  /// Rendu volontairement visible : la page n'est pas publiable en l'état.
  placeholder,
}

class PrivacyBlock {
  const PrivacyBlock(this.kind, this.text, {this.items});

  final PrivacyBlockKind kind;
  final String text;

  /// Éléments de liste (pour [PrivacyBlockKind.bullets]).
  final List<String>? items;

  factory PrivacyBlock.paragraph(String text) =>
      PrivacyBlock(PrivacyBlockKind.paragraph, text);

  factory PrivacyBlock.bullets(String title, List<String> items) =>
      PrivacyBlock(PrivacyBlockKind.bullets, title, items: items);

  factory PrivacyBlock.note(String text) =>
      PrivacyBlock(PrivacyBlockKind.note, text);

  factory PrivacyBlock.placeholder(String text) =>
      PrivacyBlock(PrivacyBlockKind.placeholder, text);
}

class PrivacySection {
  const PrivacySection({required this.title, required this.blocks});

  final String title;
  final List<PrivacyBlock> blocks;
}

/// Implémentation française.
///
/// Chaque affirmation ici est reliée à un élément réel du code :
///   - `routes/me.js`, `routes/auth.js`     → compte, mot de passe (bcrypt), avatar
///   - `routes/otp.js`                      → vérification du numéro
///   - `services/googleOAuth.js`            → connexion et contacts Google
///   - `routes/contacts.v2.js`              → synchronisation du carnet
///   - `services/smsGateProvider.js`        → SMS sortants (passerelle SMS)
///   - `services/transcriptionService.js`   → transcription (Groq)
///   - `routes/accountDeletion.js`          → suppression de compte (30 jours)
///   - `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`
///                                          → permissions demandées
class PrivacyContentFr implements PrivacyContent {
  @override
  String get updatedOn => "23 décembre 2026";

  @override
  List<PrivacySection> get sections => [
        PrivacySection(
          title: "Introduction",
          blocks: [
            PrivacyBlock.paragraph(
              "Cette page explique quelles données OmniSMS traite, pourquoi, à qui elles sont transmises et comment vous gardez la main dessus. Elle a été rédigée à partir du code de l'application et de son serveur.",
            ),
            PrivacyBlock.note(
              "Résumé : OmniSMS est un service de messagerie. Pour qu'un message arrive, il doit transiter par nos serveurs et, lorsqu'il est envoyé par SMS, par une passerelle SMS et un opérateur de téléphonie. Vos messages ne sont pas chiffrés de bout en bout, et il est impossible de promettre qu'ils ne sortent jamais de nos systèmes : les cas de transmission sont détaillés plus bas.",
            ),
          ],
        ),
        PrivacySection(
          title: "Responsable du traitement",
          blocks: [
            PrivacyBlock.placeholder(
              "EMPLACEMENT À COMPLÉTER PAR L'ÉDITEUR : raison sociale, forme juridique, adresse postale, pays d'établissement, numéro d'enregistrement et identité du représentant légal.",
            ),
            PrivacyBlock.placeholder(
              "EMPLACEMENT À COMPLÉTER : adresse e-mail de contact pour l'exercice de vos droits (accès, rectification, suppression, opposition).",
            ),
          ],
        ),
        PrivacySection(
          title: "Données que nous traitons",
          blocks: [
            PrivacyBlock.bullets(
              "Données de compte",
              const [
                "Numéro de téléphone : utilisé comme identifiant, vérifiable par un code à usage unique (OTP) envoyé par SMS.",
                "Nom d'utilisateur, nom affiché, adresse e-mail (facultative).",
                "Mot de passe : enregistré uniquement sous forme hachée (bcrypt).",
                "Photo de profil, si vous en ajoutez une.",
              ],
            ),
            PrivacyBlock.bullets(
              "Données issues de Google (si vous utilisez ce mode de connexion)",
              const [
                "Identifiant Google, adresse e-mail, nom et photo de profil transmis par Google lors de l'autorisation.",
                "Contacts Google : uniquement si vous lancez vous-même l'import.",
              ],
            ),
            PrivacyBlock.bullets(
              "Contacts",
              const [
                "Carnet d'adresses : uniquement si vous lancez la synchronisation ou l'import. Les noms et numéros concernés sont envoyés au serveur pour identifier les personnes déjà inscrites.",
              ],
            ),
            PrivacyBlock.bullets(
              "Messages et contenus",
              const [
                "Contenu des messages, date et heure, expéditeur, destinataire et statut (envoyé, remis, lu).",
                "Messages vocaux et, le cas échéant, leur transcription automatique.",
                "Groupes : nom, description, photo et liste des membres.",
                "Indication de présence (en ligne ou non) visible par vos correspondants.",
              ],
            ),
            PrivacyBlock.bullets(
              "Organisations",
              const [
                "Nom et type de l'organisation, propriétaire et membres.",
                "Le serveur permet aussi à une organisation d'enregistrer des contacts (nom, numéro de téléphone, étiquettes, champs personnalisés, refus de recevoir des messages) et des campagnes de messages.",
              ],
            ),
            PrivacyBlock.bullets(
              "Données techniques",
              const [
                "Journaux de fonctionnement : erreurs, identifiants techniques, horodatages.",
                "Jetons d'authentification permettant de maintenir votre session ouverte ; la version web les conserve dans le stockage local de votre navigateur.",
                "Jeton de notification de votre appareil et plateforme (Android ou iOS), pour les notifications.",
              ],
            ),
            PrivacyBlock.bullets(
              "Abonnements, crédits et paiements",
              const [
                "Crédits, abonnement et historique des opérations. Le paiement s'effectue sur la page d'un prestataire spécialisé.",
              ],
            ),
          ],
        ),
        PrivacySection(
          title: "Pourquoi nous les traitons",
          blocks: [
            PrivacyBlock.bullets(
              "Finalités",
              const [
                "Fournir le service : transmettre vos messages, afficher vos conversations, groupes et organisations.",
                "Identifier, parmi vos contacts, ceux qui utilisent OmniSMS et acheminer les messages par le bon canal.",
                "Vérifier votre numéro de téléphone et sécuriser votre compte.",
                "Transcrire les messages vocaux.",
                "Afficher des notifications de nouveaux messages.",
                "Protéger le service : détection des abus, limitation des envois, antifraude.",
                "Gérer les crédits et les abonnements.",
              ],
            ),
          ],
        ),
        PrivacySection(
          title: "Permissions et accès à votre appareil",
          blocks: [
            PrivacyBlock.bullets(
              "Application Android",
              const [
                "Internet : communication avec le serveur.",
                "Contacts : synchronisation de votre carnet, à votre demande.",
                "Microphone : enregistrement d'un message vocal.",
                "Photos (ou stockage sur les anciennes versions d'Android) : choix d'une photo de profil.",
                "Notifications : vous prévenir de l'arrivée d'un message.",
              ],
            ),
            PrivacyBlock.bullets(
              "Application iOS",
              const [
                "Contacts : synchronisation de votre carnet, à votre demande.",
                "Microphone : messages vocaux.",
                "Bibliothèque photo : choix d'une photo de profil.",
              ],
            ),
            PrivacyBlock.paragraph(
              "La version web demande l'accès au microphone lorsque vous enregistrez un message vocal, et au sélecteur de contacts du navigateur lorsque vous l'utilisez.",
            ),
          ],
        ),
        PrivacySection(
          title: "À qui vos données sont transmises",
          blocks: [
            PrivacyBlock.bullets(
              "Prestataires techniques identifiés dans le code",
              const [
                "Google Firebase (Firestore, stockage de fichiers, Cloud Messaging) : hébergement des données et notifications.",
                "Google OAuth : si vous vous connectez avec Google ou importez vos contacts Google.",
                "Google Fonts : la version web charge sa police depuis les serveurs de Google, qui reçoivent alors l'adresse IP de votre navigateur.",
                "Passerelle SMS (SMS Gateway for Android) puis opérateur de téléphonie : numéro du destinataire et texte, pour les envois par SMS (messages et codes de vérification).",
                "Groq : fichier audio d'un message vocal, lorsque la transcription utilise ce service.",
                "Render : hébergement du serveur de l'application.",
                "Vercel : hébergement de la version web et de cette page.",
                "LeekPay et SasPay : traitement des paiements.",
              ],
            ),
            PrivacyBlock.note(
              "Vos correspondants voient les informations nécessaires à la conversation : votre nom, votre nom d'utilisateur, votre photo et le contenu de ce que vous leur envoyez.",
            ),
          ],
        ),
        PrivacySection(
          title: "Durée de conservation",
          blocks: [
            PrivacyBlock.paragraph(
              "Après une demande de suppression de compte, le compte est immédiatement désactivé et anonymisé, puis purgé après 30 jours (délai configurable côté serveur).",
            ),
            PrivacyBlock.placeholder(
              "EMPLACEMENT À COMPLÉTER : durées de conservation des messages, des journaux techniques, des contacts et des pièces jointes. Elles doivent être décidées par l'éditeur puis appliquées techniquement.",
            ),
          ],
        ),
        PrivacySection(
          title: "Sécurité",
          blocks: [
            PrivacyBlock.bullets(
              "Mesures en place",
              const [
                "Échanges chiffrés entre l'application et le serveur (HTTPS).",
                "Mots de passe hachés avec bcrypt.",
                "Authentification par jeton.",
                "Jetons d'accès durables de Google conservés chiffrés.",
                "Dans les demandes de suppression, les numéros de téléphone sont hachés.",
              ],
            ),
            PrivacyBlock.note(
              "Les messages ne sont pas chiffrés de bout en bout. Ils sont stockés sur nos serveurs pour pouvoir être distribués à vos correspondants. N'utilisez pas l'application pour transmettre des secrets dont la divulgation serait critique.",
            ),
          ],
        ),
        PrivacySection(
          title: "Vos droits",
          blocks: [
            PrivacyBlock.paragraph(
              "Selon la réglementation applicable dans votre pays, vous pouvez demander l'accès à vos données, leur rectification, leur suppression, la limitation ou l'opposition à certains traitements.",
            ),
            PrivacyBlock.bullets(
              "Ce que vous pouvez faire directement",
              const [
                "Consulter et corriger votre profil depuis les paramètres.",
                "Supprimer votre compte depuis l'application : Paramètres → Supprimer mon compte.",
                "Révoquer les permissions dans les réglages de votre appareil.",
              ],
            ),
            PrivacyBlock.placeholder(
              "EMPLACEMENT À COMPLÉTER : procédure et adresse pour exercer vos droits par écrit, délai de réponse, et autorité de protection des données compétente.",
            ),
          ],
        ),
        PrivacySection(
          title: "Suppression du compte",
          blocks: [
            PrivacyBlock.paragraph(
              "Vous pouvez supprimer votre compte depuis l'application (Paramètres → Supprimer mon compte) ou demander sa suppression sans l'application, sur https://omnisms-backend.onrender.com/api/account/web",
            ),
            PrivacyBlock.bullets(
              "Ce qui se passe",
              const [
                "Votre profil (nom, e-mail, photo, numéro de téléphone) est effacé ou anonymisé, et vous êtes retiré des groupes.",
                "Les messages que vous avez envoyés ne sont pas effacés : votre identité en est retirée, mais leur contenu et leur transcription restent disponibles pour les destinataires.",
                "Les fichiers audio que vous avez envoyés sont retirés du serveur et les jetons de notification supprimés.",
                "Vos crédits restants sont perdus.",
                "Si vous êtes propriétaire d'une organisation, vous devez d'abord en transférer la propriété.",
                "Le compte est purgé après 30 jours.",
              ],
            ),
          ],
        ),
        PrivacySection(
          title: "Publicité",
          blocks: [
            PrivacyBlock.paragraph(
              "L'application n'intègre aucune régie publicitaire, n'affiche aucune publicité et ne collecte aucun identifiant publicitaire.",
            ),
          ],
        ),
        PrivacySection(
          title: "Mineurs",
          blocks: [
            PrivacyBlock.placeholder(
              "EMPLACEMENT À COMPLÉTER : âge minimum d'utilisation et sort des comptes de mineurs. Aucune règle d'âge n'est aujourd'hui appliquée par l'application.",
            ),
          ],
        ),
        PrivacySection(
          title: "Modifications de cette page",
          blocks: [
            PrivacyBlock.paragraph(
              "Cette page peut évoluer avec l'application. La date de dernière mise à jour figure en haut de page.",
            ),
          ],
        ),
      ];
}

/// Sélection du contenu selon la langue.
///
/// Le français est la langue de référence. Une nouvelle langue s'ajoute
/// simplement ici, sans modifier la mise en page.
PrivacyContent privacyContentFor(Locale? locale) {
  switch (locale?.languageCode) {
    // case 'en': return PrivacyContentEn();
    default:
      return PrivacyContentFr();
  }
}
