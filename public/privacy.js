/* ============================================================================
 * OmniSMS : Politique de confidentialité (PWA)
 * ----------------------------------------------------------------------------
 * Même contenu que `lib/screens/legal/privacy_content.dart` (application
 * Flutter). Deux bases de code distinctes, un seul texte : toute modification
 * doit être reportée des deux côtés.
 *
 * RÈGLE DE RÉDACTION (identique à la version Flutter) :
 *   - seules des informations VÉRIFIABLES dans le code sont affirmées ;
 *   - l'identité légale, les contacts et les durées de conservation sont des
 *     EMPLACEMENTS « À COMPLÉTER », jamais des inventions.
 *
 * Structure prête pour l'ajout d'autres langues : `PRIVACY_CONTENT.fr`, puis
 * `PRIVACY_CONTENT.en`, etc. + `pickPrivacyContent(lang)`.
 * ========================================================================== */
(function (global) {
  'use strict';

  var fr = {
    updatedOn: "23 décembre 2026",
    sections: [
      {
        title: "Introduction",
        blocks: [
          { type: 'p', text: "Cette page explique quelles données OmniSMS traite, pourquoi, à qui elles sont transmises et comment vous gardez la main dessus. Elle a été rédigée à partir du code de l'application et de son serveur." },
          { type: 'note', text: "Résumé : OmniSMS est un service de messagerie. Pour qu'un message arrive, il doit transiter par nos serveurs et, lorsqu'il est envoyé par SMS, par une passerelle SMS et un opérateur de téléphonie. Vos messages ne sont pas chiffrés de bout en bout, et il est impossible de promettre qu'ils ne sortent jamais de nos systèmes : les cas de transmission sont détaillés plus bas." },
        ]
      },
      {
        title: "Responsable du traitement",
        blocks: [
          { type: 'todo', text: "EMPLACEMENT À COMPLÉTER PAR L'ÉDITEUR : raison sociale, forme juridique, adresse postale, pays d'établissement, numéro d'enregistrement et identité du représentant légal." },
          { type: 'todo', text: "EMPLACEMENT À COMPLÉTER : adresse e-mail de contact pour l'exercice de vos droits (accès, rectification, suppression, opposition)." },
        ]
      },
      {
        title: "Données que nous traitons",
        blocks: [
          { type: 'ul', text: "Données de compte", items: [
            "Numéro de téléphone : utilisé comme identifiant, vérifiable par un code à usage unique (OTP) envoyé par SMS.",
            "Nom d'utilisateur, nom affiché, adresse e-mail (facultative).",
            "Mot de passe : enregistré uniquement sous forme hachée (bcrypt).",
            "Photo de profil, si vous en ajoutez une.",
          ]},
          { type: 'ul', text: "Données issues de Google (si vous utilisez ce mode de connexion)", items: [
            "Identifiant Google, adresse e-mail, nom et photo de profil transmis par Google lors de l'autorisation.",
            "Contacts Google : uniquement si vous lancez vous-même l'import.",
          ]},
          { type: 'ul', text: "Contacts", items: [
            "Carnet d'adresses : uniquement si vous lancez la synchronisation ou l'import. Les noms et numéros concernés sont envoyés au serveur pour identifier les personnes déjà inscrites.",
          ]},
          { type: 'ul', text: "Messages et contenus", items: [
            "Contenu des messages, date et heure, expéditeur, destinataire et statut (envoyé, remis, lu).",
            "Messages vocaux et, le cas échéant, leur transcription automatique.",
            "Groupes : nom, description, photo et liste des membres.",
            "Indication de présence (en ligne ou non) visible par vos correspondants.",
          ]},
          { type: 'ul', text: "Organisations", items: [
            "Nom et type de l'organisation, propriétaire et membres.",
            "Le serveur permet aussi à une organisation d'enregistrer des contacts (nom, numéro de téléphone, étiquettes, champs personnalisés, refus de recevoir des messages) et des campagnes de messages.",
          ]},
          { type: 'ul', text: "Données techniques", items: [
            "Journaux de fonctionnement : erreurs, identifiants techniques, horodatages.",
            "Jetons d'authentification permettant de maintenir votre session ouverte ; la version web les conserve dans le stockage local de votre navigateur.",
            "Jeton de notification de votre appareil et plateforme (Android ou iOS), pour les notifications.",
          ]},
          { type: 'ul', text: "Abonnements, crédits et paiements", items: [
            "Crédits, abonnement et historique des opérations. Le paiement s'effectue sur la page d'un prestataire spécialisé.",
          ]},
        ]
      },
      {
        title: "Pourquoi nous les traitons",
        blocks: [
          { type: 'ul', text: "Finalités", items: [
            "Fournir le service : transmettre vos messages, afficher vos conversations, groupes et organisations.",
            "Identifier, parmi vos contacts, ceux qui utilisent OmniSMS et acheminer les messages par le bon canal.",
            "Vérifier votre numéro de téléphone et sécuriser votre compte.",
            "Transcrire les messages vocaux.",
            "Afficher des notifications de nouveaux messages.",
            "Protéger le service : détection des abus, limitation des envois, antifraude.",
            "Gérer les crédits et les abonnements.",
          ]},
        ]
      },
      {
        title: "Permissions et accès à votre appareil",
        blocks: [
          { type: 'ul', text: "Application Android", items: [
            "Internet : communication avec le serveur.",
            "Contacts : synchronisation de votre carnet, à votre demande.",
            "Microphone : enregistrement d'un message vocal.",
            "Photos (ou stockage sur les anciennes versions d'Android) : choix d'une photo de profil.",
            "Notifications : vous prévenir de l'arrivée d'un message.",
          ]},
          { type: 'ul', text: "Application iOS", items: [
            "Contacts : synchronisation de votre carnet, à votre demande.",
            "Microphone : messages vocaux.",
            "Bibliothèque photo : choix d'une photo de profil.",
          ]},
          { type: 'p', text: "La version web demande l'accès au microphone lorsque vous enregistrez un message vocal, et au sélecteur de contacts du navigateur lorsque vous l'utilisez." },
        ]
      },
      {
        title: "À qui vos données sont transmises",
        blocks: [
          { type: 'ul', text: "Prestataires techniques identifiés dans le code", items: [
            "Google Firebase (Firestore, stockage de fichiers, Cloud Messaging) : hébergement des données et notifications.",
            "Google OAuth : si vous vous connectez avec Google ou importez vos contacts Google.",
            "Google Fonts : la version web charge sa police depuis les serveurs de Google, qui reçoivent alors l'adresse IP de votre navigateur.",
            "Passerelle SMS (SMS Gateway for Android) puis opérateur de téléphonie : numéro du destinataire et texte, pour les envois par SMS (messages et codes de vérification).",
            "Groq : fichier audio d'un message vocal, lorsque la transcription utilise ce service.",
            "Render : hébergement du serveur de l'application.",
            "Vercel : hébergement de la version web et de cette page.",
            "LeekPay et SasPay : traitement des paiements.",
          ]},
          { type: 'note', text: "Vos correspondants voient les informations nécessaires à la conversation : votre nom, votre nom d'utilisateur, votre photo et le contenu de ce que vous leur envoyez." },
        ]
      },
      {
        title: "Durée de conservation",
        blocks: [
          { type: 'p', text: "Après une demande de suppression de compte, le compte est immédiatement désactivé et anonymisé, puis purgé après 30 jours (délai configurable côté serveur)." },
          { type: 'todo', text: "EMPLACEMENT À COMPLÉTER : durées de conservation des messages, des journaux techniques, des contacts et des pièces jointes. Elles doivent être décidées par l'éditeur puis appliquées techniquement." },
        ]
      },
      {
        title: "Sécurité",
        blocks: [
          { type: 'ul', text: "Mesures en place", items: [
            "Échanges chiffrés entre l'application et le serveur (HTTPS).",
            "Mots de passe hachés avec bcrypt.",
            "Authentification par jeton.",
            "Jetons d'accès durables de Google conservés chiffrés.",
            "Dans les demandes de suppression, les numéros de téléphone sont hachés.",
          ]},
          { type: 'note', text: "Les messages ne sont pas chiffrés de bout en bout. Ils sont stockés sur nos serveurs pour pouvoir être distribués à vos correspondants. N'utilisez pas l'application pour transmettre des secrets dont la divulgation serait critique." },
        ]
      },
      {
        title: "Vos droits",
        blocks: [
          { type: 'p', text: "Selon la réglementation applicable dans votre pays, vous pouvez demander l'accès à vos données, leur rectification, leur suppression, la limitation ou l'opposition à certains traitements." },
          { type: 'ul', text: "Ce que vous pouvez faire directement", items: [
            "Consulter et corriger votre profil depuis les paramètres.",
            "Supprimer votre compte depuis l'application : Paramètres → Supprimer mon compte.",
            "Révoquer les permissions dans les réglages de votre appareil.",
          ]},
          { type: 'todo', text: "EMPLACEMENT À COMPLÉTER : procédure et adresse pour exercer vos droits par écrit, délai de réponse, et autorité de protection des données compétente." },
        ]
      },
      {
        title: "Suppression du compte",
        blocks: [
          { type: 'p', text: "Vous pouvez supprimer votre compte depuis l'application (Paramètres → Supprimer mon compte) ou demander sa suppression sans l'application, sur https://omnisms-backend.onrender.com/api/account/web" },
          { type: 'ul', text: "Ce qui se passe", items: [
            "Votre profil (nom, e-mail, photo, numéro de téléphone) est effacé ou anonymisé, et vous êtes retiré des groupes.",
            "Les messages que vous avez envoyés ne sont pas effacés : votre identité en est retirée, mais leur contenu et leur transcription restent disponibles pour les destinataires.",
            "Les fichiers audio que vous avez envoyés sont retirés du serveur et les jetons de notification supprimés.",
            "Vos crédits restants sont perdus.",
            "Si vous êtes propriétaire d'une organisation, vous devez d'abord en transférer la propriété.",
            "Le compte est purgé après 30 jours.",
          ]},
        ]
      },
      {
        title: "Publicité",
        blocks: [
          { type: 'p', text: "L'application n'intègre aucune régie publicitaire, n'affiche aucune publicité et ne collecte aucun identifiant publicitaire." },
        ]
      },
      {
        title: "Mineurs",
        blocks: [
          { type: 'todo', text: "EMPLACEMENT À COMPLÉTER : âge minimum d'utilisation et sort des comptes de mineurs. Aucune règle d'âge n'est aujourd'hui appliquée par l'application." },
        ]
      },
      {
        title: "Modifications de cette page",
        blocks: [
          { type: 'p', text: "Cette page peut évoluer avec l'application. La date de dernière mise à jour figure en haut de page." },
        ]
      },
    ]
  };

  var CONTENT = { fr: fr };

  /* ── Rendu ───────────────────────────────────────────────────────────── */

  function escapeHtml(s) {
    return String(s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function renderBlock(b) {
    if (b.type === 'p') {
      return '<p class="privacy-p">' + escapeHtml(b.text) + '</p>';
    }
    if (b.type === 'note') {
      return '<div class="privacy-note">' + escapeHtml(b.text) + '</div>';
    }
    if (b.type === 'todo') {
      return '<div class="privacy-todo"><strong>À compléter</strong> : ' +
        escapeHtml(b.text) + '</div>';
    }
    if (b.type === 'ul') {
      var lis = (b.items || []).map(function (i) {
        return '<li>' + escapeHtml(i) + '</li>';
      }).join('');
      return '<p class="privacy-ul-title">' + escapeHtml(b.text) + '</p>' +
        '<ul class="privacy-ul">' + lis + '</ul>';
    }
    return '';
  }

  /** Rend la politique dans l'élément `el`. */
  function render(el, lang) {
    if (!el) return;
    var c = CONTENT[lang] || CONTENT.fr;
    var html = '<div class="privacy-card">' +
      '<h1 class="privacy-h1">Politique de confidentialité</h1>' +
      '<p class="privacy-updated">Dernière mise à jour : ' +
      escapeHtml(c.updatedOn) + '</p>' +
      '<div class="privacy-note">Cette page décrit le fonctionnement réel de ' +
      "l'application. Les emplacements marqués « À compléter » doivent être " +
      "renseignés par l'éditeur avant publication : ils concernent l'identité " +
      'légale, les contacts et les durées de conservation.</div>';

    c.sections.forEach(function (s) {
      html += '<section class="privacy-section">' +
        '<h2 class="privacy-h2">' + escapeHtml(s.title) + '</h2>' +
        s.blocks.map(renderBlock).join('') +
        '</section>';
    });

    html += '<p class="privacy-footer">Document technique décrivant les ' +
      "traitements réellement mis en œuvre. Il ne constitue pas un avis " +
      "juridique et n'a pas valeur d'engagement contractuel tant que les " +
      "emplacements « À compléter » n'ont pas été validés par l'éditeur.</p>";
    html += '</div>';

    el.innerHTML = html;
  }

  /** Vrai si l'URL courante est la route publique /privacy. */
  function isRoute(pathname) {
    var p = String(pathname || (global.location && global.location.pathname) || '');
    return p.replace(/\/+$/, '') === '/privacy';
  }

  global.OmniSmsPrivacy = {
    content: CONTENT,
    render: render,
    isRoute: isRoute
  };
})(window);
