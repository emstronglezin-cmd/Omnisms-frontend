/**
 * Écran de maintenance OmniSMS — PWA.
 *
 * Lit la route publique `GET /api/status` du backend et, si la maintenance est
 * active pour la plateforme web, remplace l'application par une page
 * d'information. Le contenu de cette page vient intégralement du serveur : la
 * page publique ne décide jamais seule de bloquer l'accès.
 *
 * Règle d'or : **échec ouvert**. Si le serveur est injoignable, lent, ou si la
 * route n'existe pas encore (404), la PWA s'ouvre normalement. Un incident sur
 * la route d'état ne doit jamais empêcher l'utilisation du service.
 *
 * Aucun secret, aucun jeton : cette route est publique et ne renvoie que
 * l'état du service.
 */
(function (racine) {
  'use strict';

  var ENDPOINT = 'https://omnisms-backend.onrender.com/api/status';
  var DELAI_MS = 8000;

  /**
   * Interprète la réponse du serveur.
   * @param {object|null} charge corps JSON de /api/status
   * @param {string} plateforme 'web' | 'android' | 'ios'
   * @returns {{actif: boolean, message: string, fin: string|null}}
   */
  function interpreter(charge, plateforme) {
    var vide = { actif: false, message: '', fin: null };
    if (!charge || typeof charge !== 'object' || !charge.maintenance) return vide;

    var m = charge.maintenance;
    if (m.enabled !== true) return vide;

    // `blockedSurfaces` vide = toutes les plateformes sont bloquées.
    if (Array.isArray(m.blockedSurfaces) && m.blockedSurfaces.length > 0) {
      if (m.blockedSurfaces.indexOf(plateforme) === -1) return vide;
    }

    var message =
      typeof m.message === 'string' && m.message.trim()
        ? m.message.trim().slice(0, 400)
        : 'Le service est momentanément indisponible. Nous revenons très vite.';

    return { actif: true, message: message, fin: m.endsAt || null };
  }

  /** Charge l'état public. Toute erreur renvoie `null` (échec ouvert). */
  function charger(fetchImpl, delaiMs) {
    var f = fetchImpl || (typeof fetch === 'function' ? fetch : null);
    if (!f) return Promise.resolve(null);

    var controleur = null;
    var signal;
    try {
      controleur = new AbortController();
      signal = controleur.signal;
    } catch (e) {
      signal = undefined;
    }

    var minuteur = setTimeout(function () {
      if (controleur) controleur.abort();
    }, delaiMs || DELAI_MS);

    return Promise.resolve(
      f(ENDPOINT, {
        method: 'GET',
        headers: { Accept: 'application/json' },
        cache: 'no-store',
        signal: signal,
      }),
    )
      .then(function (reponse) {
        if (!reponse || !reponse.ok) return null;
        return reponse.json();
      })
      .catch(function () {
        return null;
      })
      .then(function (charge) {
        clearTimeout(minuteur);
        return charge;
      });
  }

  function echapper(texte) {
    return String(texte)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function heureLisible(iso) {
    if (!iso) return '';
    var d = new Date(iso);
    if (isNaN(d.getTime())) return '';
    try {
      return d.toLocaleString('fr-FR', {
        weekday: 'long',
        hour: '2-digit',
        minute: '2-digit',
      });
    } catch (e) {
      return d.toISOString();
    }
  }

  /** Construit la page affichée à l'utilisateur. */
  function rendre(etat) {
    var fin = heureLisible(etat.fin);
    return (
      '<div class="maintenance-carte" role="alertdialog" aria-labelledby="maintenance-titre" aria-describedby="maintenance-texte">' +
      '<div class="maintenance-icone" aria-hidden="true">' +
      '<svg viewBox="0 0 24 24" width="44" height="44" fill="currentColor">' +
      '<path d="M22.7 19l-9.1-9.1c.9-2.3.4-5-1.5-6.9-2-2-5-2.4-7.4-1.3L9 6 6 9 1.6 4.7C.4 7.1.9 10.1 2.9 12.1c1.9 1.9 4.6 2.4 6.9 1.5l9.1 9.1c.4.4 1 .4 1.4 0l2.3-2.3c.5-.4.5-1.1.1-1.4z"/>' +
      '</svg></div>' +
      '<h1 id="maintenance-titre">Maintenance en cours</h1>' +
      '<p id="maintenance-texte" class="maintenance-message">' +
      echapper(etat.message) +
      '</p>' +
      (fin ? '<p class="maintenance-fin">Retour prévu : ' + echapper(fin) + '</p>' : '') +
      '<div class="maintenance-actions">' +
      '<button type="button" id="maintenance-reessayer" class="btn-primary">Réessayer</button>' +
      '<a class="btn-text" href="/privacy-policy">Politique de confidentialité</a>' +
      '</div>' +
      '<p class="maintenance-note">Vos messages restent enregistrés sur nos serveurs et seront disponibles dès la réouverture.</p>' +
      '</div>'
    );
  }

  /** Affiche la page de maintenance et neutralise le reste de l'interface. */
  function afficher(doc, etat, reessayer) {
    var conteneur = doc.getElementById('ecran-maintenance');
    if (!conteneur) {
      conteneur = doc.createElement('div');
      conteneur.id = 'ecran-maintenance';
      doc.body.appendChild(conteneur);
    }
    conteneur.className = 'maintenance-ecran';
    conteneur.innerHTML = rendre(etat);
    doc.body.classList.add('maintenance-active');

    var bouton = doc.getElementById('maintenance-reessayer');
    if (bouton && reessayer) {
      bouton.addEventListener('click', function () {
        bouton.disabled = true;
        bouton.textContent = 'Vérification…';
        reessayer();
      });
    }
    return conteneur;
  }

  /**
   * Point d'entrée utilisé par `app.js` au démarrage.
   * @returns {Promise<boolean>} `true` si l'écran de maintenance a été affiché.
   */
  function verifierAuDemarrage(options) {
    var o = options || {};
    var doc = o.document || racine.document;
    if (!doc) return Promise.resolve(false);

    return charger(o.fetch, o.delaiMs).then(function (charge) {
      var etat = interpreter(charge, o.plateforme || 'web');
      if (!etat.actif) return false;

      afficher(doc, etat, function () {
        charger(o.fetch, o.delaiMs).then(function (nouvelleCharge) {
          var nouveau = interpreter(nouvelleCharge, o.plateforme || 'web');
          if (nouveau.actif) {
            var bouton = doc.getElementById('maintenance-reessayer');
            if (bouton) {
              bouton.disabled = false;
              bouton.textContent = 'Réessayer';
            }
            return;
          }
          if (typeof racine.location !== 'undefined' && racine.location.reload) {
            racine.location.reload();
          }
        });
      });
      return true;
    });
  }

  racine.OmniSmsMaintenance = {
    ENDPOINT: ENDPOINT,
    interpreter: interpreter,
    charger: charger,
    rendre: rendre,
    afficher: afficher,
    verifierAuDemarrage: verifierAuDemarrage,
  };

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = racine.OmniSmsMaintenance;
  }
})(typeof window !== 'undefined' ? window : globalThis);
