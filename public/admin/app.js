'use strict';

/**
 * Console d'administration OmniSMS.
 *
 * Le navigateur ne parle qu'à quatre fonctions du même domaine :
 * `/api/console-session`, `/api/console-login`, `/api/console-logout` et
 * `/api/console-proxy`. Aucun jeton du backend ne transite par cette page.
 *
 * La clé de console (`sessionStorage`) est exigée par le relais en plus du
 * cookie : elle est remise une seule fois, à la connexion, et disparaît à la
 * fermeture de l'onglet. Conséquence assumée : recharger la page oblige à
 * ressaisir le mot de passe.
 *
 * Les sections reflètent les routes RÉELLEMENT montées par le backend
 * (`/api/admin/stats`, `users`, `user/:id`, `subscriptions`, `payments`,
 * `credits/…`). La maintenance et les annonces sont préparées mais dépendent
 * d'une route encore absente côté serveur : l'interface le dit clairement au
 * lieu de faire croire que l'action a fonctionné.
 */

const $ = (sel) => document.querySelector(sel);
const $$ = (sel) => Array.from(document.querySelectorAll(sel));

const CLE_STORAGE = 'omnisms_console_key';

// Affiché en pied de page : permet de vérifier d'un coup d'œil que le
// navigateur exécute bien la dernière version (et pas une copie en cache).
const VERSION_CONSOLE = '2026-12-23.6';

/** Retire espaces et caractères invisibles ajoutés par les claviers mobiles. */
function nettoyerMotDePasse(valeur) {
  return String(valeur || '').replace(/[\s\u00A0\u1680\u2000-\u200D\u2028\u2029\u202F\u205F\u3000\uFEFF]/g, '');
}

const etat = {
  authentifie: false,
  backendConfigure: false,
  section: 'vue',
  curseurUtilisateurs: null,
};

/**
 * Journal technique affiché sur l'écran de connexion. Il existe pour un cas
 * précis : un navigateur où « rien ne se passe » et où l'on ne peut pas ouvrir
 * la console de développement. Chaque étape y laisse une ligne datée.
 */
const lignesJournal = [];
function journal(texte) {
  const heure = new Date().toLocaleTimeString('fr-FR');
  lignesJournal.push(`${heure} · ${texte}`);
  while (lignesJournal.length > 8) lignesJournal.shift();
  const zone = $('#journal-connexion');
  if (zone) {
    zone.textContent = lignesJournal.join('\n');
    zone.hidden = false;
  }
}

function lireCle() {
  try {
    return sessionStorage.getItem(CLE_STORAGE) || '';
  } catch {
    return '';
  }
}

function ecrireCle(valeur) {
  try {
    if (valeur) sessionStorage.setItem(CLE_STORAGE, valeur);
    else sessionStorage.removeItem(CLE_STORAGE);
  } catch {
    /* stockage indisponible : la connexion échouera proprement */
  }
}

/* ── Appels ───────────────────────────────────────────────────────────── */

async function appelApi(chemin, options = {}) {
  const minuteur = new AbortController();
  const delai = setTimeout(() => minuteur.abort(), 20000);
  let reponse;
  try {
    reponse = await fetch(chemin, {
      method: options.method || 'GET',
      credentials: 'same-origin',
      signal: minuteur.signal,
      headers: {
        'Content-Type': 'application/json',
        'X-Admin-Request': '1',
        'X-Console-Key': lireCle(),
      },
      body: options.body ? JSON.stringify(options.body) : undefined,
    });
  } catch (echec) {
    clearTimeout(delai);
    if (echec && echec.name === 'AbortError') {
      journal(`délai dépassé sur ${chemin} (20 s)`);
      throw new Error('le serveur n’a pas répondu en 20 secondes');
    }
    journal(`requête bloquée sur ${chemin} : ${echec && echec.message}`);
    throw echec;
  }
  clearTimeout(delai);
  journal(`${chemin} → HTTP ${reponse.status}`);
  let donnees = {};
  try {
    donnees = await reponse.json();
  } catch {
    donnees = { success: false, code: 'BAD_RESPONSE' };
  }
  if (reponse.status === 401 && chemin !== '/api/console-login' && chemin !== '/api/console-session') {
    basculerConnexion(false);
  }
  return { statut: reponse.status, ...donnees };
}

/** Appel de l'API d'administration du backend, via la fonction relais. */
function apiBackend(chemin, methode = 'GET', corps = null) {
  return appelApi('/api/console-proxy', {
    method: 'POST',
    body: { method: methode, path: chemin, body: corps },
  });
}

/* ── Retour visuel ────────────────────────────────────────────────────── */

function message(texte, type = 'erreur') {
  const cible = type === 'succes' ? $('#bandeau-succes') : $('#bandeau-erreur');
  cible.textContent = texte;
  cible.hidden = false;
  clearTimeout(cible._minuteur);
  cible._minuteur = setTimeout(() => {
    cible.hidden = true;
  }, 7000);
}

function bandeauBackend(texte) {
  const bandeau = $('#bandeau-backend');
  bandeau.textContent = texte;
  bandeau.hidden = false;
}

function signalerErreur(reponse, contexte) {
  // Réponses du backend : { error, code } — pas de champ `message`.
  const detail = reponse.error || reponse.message || reponse.code || 'échec';
  if (reponse.statut === 404 && reponse.code === 'ADMIN_ROUTE_NOT_FOUND') {
    message(`${contexte} : cette route n'existe pas encore côté backend.`, 'erreur');
    return;
  }
  if (reponse.statut === 403 && reponse.code === 'INVALID_ADMIN_KEY') {
    bandeauBackend(
      "Le backend refuse la clé d'administration (403). Sur Render, la variable ADMIN_KEY " +
        'doit contenir exactement le jeton BACKEND_ADMIN_TOKEN du projet Vercel.',
    );
    return;
  }
  if (reponse.statut === 401 && reponse.code === 'NO_ADMIN_KEY') {
    bandeauBackend(
      "Le backend n'a pas de clé d'administration configurée (ADMIN_KEY absent sur Render). " +
        'Voir docs/CONSOLE_ADMIN.md.',
    );
    return;
  }
  if (reponse.statut === 429 && reponse.code === 'ADMIN_RATE_LIMIT') {
    message(`${contexte} : trop de requêtes, patientez quelques minutes.`, 'erreur');
    return;
  }
  message(`${contexte} : ${detail}`, 'erreur');
}

function echapper(valeur) {
  return String(valeur === null || valeur === undefined ? '' : valeur)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function dateLisible(valeur) {
  if (!valeur) return '—';
  // Les dates Firestore arrivent parfois sous la forme { _seconds, _nanoseconds }.
  let brut = valeur;
  if (typeof valeur === 'object' && valeur._seconds !== undefined) {
    brut = new Date(valeur._seconds * 1000).toISOString();
  }
  const d = new Date(brut);
  return Number.isNaN(d.getTime()) ? echapper(String(valeur)) : d.toLocaleString('fr-FR');
}

/**
 * Construit un tableau. Une ligne peut être donnée soit comme liste de
 * cellules, soit comme HTML déjà assemblé (les lignes d'utilisateurs portent
 * des boutons d'action). Les deux formes doivent être acceptées : passer du
 * HTML à une fonction qui appelle `join` faisait échouer tout l'affichage.
 */
function tableau(entetes, lignes) {
  const liste = Array.isArray(lignes) ? lignes : [];
  if (!liste.length) return '<p class="vide">Aucun élément.</p>';
  const th = entetes.map((e) => `<th>${echapper(e)}</th>`).join('');
  const tr = liste
    .map((l) => `<tr>${Array.isArray(l) ? l.join('') : String(l)}</tr>`)
    .join('');
  return `<table><thead><tr>${th}</tr></thead><tbody>${tr}</tbody></table>`;
}

/* ── Connexion ────────────────────────────────────────────────────────── */

function basculerConnexion(authentifie) {
  etat.authentifie = authentifie;
  $('#ecran-connexion').hidden = authentifie;
  $('#ecran-console').hidden = !authentifie;
  if (authentifie) {
    // On repart du haut de la console : sans cela, un défilement hérité du
    // formulaire laissait l'écran au mauvais endroit.
    try {
      window.scrollTo(0, 0);
    } catch {
      /* ignore */
    }
    chargerSection(etat.section);
  } else {
    $('#champ-mot-de-passe').focus();
  }
}

async function verifierSession() {
  const r = await appelApi('/api/console-session');
  const d = r.data || {};
  if (!d.configured) {
    $('#erreur-connexion').textContent =
      'Administration non configurée : ADMIN_PASSWORD_HASH et ADMIN_SESSION_SECRET manquent dans Vercel.';
    $('#erreur-connexion').hidden = false;
    $('#bouton-connexion').disabled = true;
  }
  etat.backendConfigure = !!d.backendConfigured;
  majBadgeBackend();

  // Cookie valide mais clé de console absente (page rechargée, onglet rouvert) :
  // le relais refuserait les appels, on redemande donc le mot de passe.
  const authentifie = !!d.authenticated && !!lireCle();
  if (d.authenticated && !lireCle()) await appelApi('/api/console-logout', { method: 'POST' });
  basculerConnexion(authentifie);
  if (authentifie && d.expiresAt) {
    $('#pied-session').textContent = `Session valable jusqu'à ${dateLisible(d.expiresAt)}`;
  }
}

function majBadgeBackend() {
  const badge = $('#etat-backend');
  if (!etat.backendConfigure) {
    badge.textContent = 'Backend : non configuré';
    badge.className = 'badge badge-ko';
  } else {
    badge.textContent = 'Backend : configuré';
    badge.className = 'badge badge-ok';
  }
}

$('#bouton-connexion').addEventListener('click', () => journal('clic sur « Se connecter »'));

$('#formulaire-connexion').addEventListener('submit', async (e) => {
  e.preventDefault();
  const bouton = $('#bouton-connexion');
  const erreur = $('#erreur-connexion');
  const motDePasse = nettoyerMotDePasse($('#champ-mot-de-passe').value);
  journal(`envoi du mot de passe (${motDePasse.length} caractères)`);
  if (!motDePasse) {
    erreur.textContent = 'Saisissez le mot de passe.';
    erreur.hidden = false;
    return;
  }
  bouton.disabled = true;
  const libelle = bouton.textContent;
  bouton.textContent = 'Connexion…';
  try {
    const r = await appelApi('/api/console-login', { method: 'POST', body: { password: motDePasse } });
    if (r.success) {
      $('#champ-mot-de-passe').value = '';
      if (r.data && r.data.consoleKey) ecrireCle(r.data.consoleKey);
      journal('mot de passe accepté, ouverture de la console');
      basculerConnexion(true);
      await verifierSession();
    } else {
      const code = r.code ? ` [${r.code}]` : '';
      journal(`refusé : ${r.code || 'sans code'}`);
      erreur.textContent = `${r.message || 'Connexion impossible.'}${code}`;
      erreur.hidden = false;
    }
  } catch (echec) {
    const detail = echec && echec.message ? echec.message : 'inconnu';
    journal(`échec : ${detail}`);
    erreur.textContent = `Connexion impossible : ${detail}.`;
    erreur.hidden = false;
  } finally {
    bouton.disabled = false;
    bouton.textContent = libelle;
  }
});

$('#bouton-deconnexion').addEventListener('click', async () => {
  await appelApi('/api/console-logout', { method: 'POST' });
  ecrireCle('');
  basculerConnexion(false);
});

/* ── Navigation ───────────────────────────────────────────────────────── */

$$('.onglet').forEach((onglet) => {
  onglet.addEventListener('click', () => {
    etat.section = onglet.dataset.section;
    $$('.onglet').forEach((o) => o.classList.toggle('actif', o === onglet));
    $$('.panneau').forEach((p) => p.classList.toggle('actif', p.dataset.panneau === etat.section));
    chargerSection(etat.section);
  });
});

function chargerSection(section) {
  if (!etat.authentifie) return;
  const actions = {
    vue: chargerVue,
    utilisateurs: () => chargerUtilisateurs(),
    abonnements: chargerAbonnements,
    paiements: chargerPaiements,
    credits: chargerCredits,
    maintenance: chargerMaintenance,
    annonces: chargerAnnonces,
  };
  (actions[section] || chargerVue)();
}

/* ── Vue d'ensemble ───────────────────────────────────────────────────── */

async function chargerVue() {
  const hote = $('#cartes-vue');
  const r = await apiBackend('/api/admin/stats');
  if (!r.stats) {
    hote.innerHTML = '<p class="vide">Statistiques indisponibles.</p>';
    if (!r.success && r.statut !== 404) signalerErreur(r, 'Statistiques');
  } else {
    const s = r.stats;
    const cartes = [
      ['Utilisateurs', s.totalUsers],
      ['Abonnés', s.subscribedUsers],
      ['Abonnements enregistrés', s.subscriptions],
      ['Paiements', s.totalPayments],
      ['Paiements réussis', s.successfulPayments],
    ];
    hote.innerHTML = cartes
      .map(
        ([libelle, valeur]) =>
          `<div class="carte"><div class="carte-valeur">${echapper(valeur === undefined ? '—' : valeur)}</div><div class="carte-libelle">${echapper(libelle)}</div></div>`,
      )
      .join('');
  }

  const sante = await apiBackend('/api/admin/health');
  $('#apercu-sante').textContent = sante.status
    ? JSON.stringify(sante, null, 2)
    : 'Santé indisponible : la clé d’administration a-t-elle été acceptée par le backend ?';
  if (!sante.status && sante.code) signalerErreur(sante, 'Santé');
}

/* ── Utilisateurs ─────────────────────────────────────────────────────── */

async function chargerUtilisateurs(suite) {
  const filtre = $('#filtre-utilisateurs').value;
  const curseur = suite ? etat.curseurUtilisateurs : null;
  const requete =
    `/api/admin/users?limit=25` +
    (filtre ? `&subscribed=${filtre}` : '') +
    (curseur ? `&after=${encodeURIComponent(curseur)}` : '');
  const r = await apiBackend(requete);
  const hote = $('#table-utilisateurs');
  if (!r.users) {
    hote.innerHTML = '<p class="vide">Liste indisponible.</p>';
    if (r.code) signalerErreur(r, 'Utilisateurs');
    return;
  }
  etat.curseurUtilisateurs = r.nextAfter || null;
  $('#bouton-page-suivante').hidden = !etat.curseurUtilisateurs;
  hote.innerHTML = tableau(
    ['Identifiant', 'Abonné', 'Depuis', 'Moyen', 'Montant', 'Actions'],
    r.users.map(
      (u) => `
      <tr>
        <td><code>${echapper(u.userId)}</code><br><span class="etiquette">${dateLisible(u.createdAt)}</span></td>
        <td><span class="etiquette ${u.isSubscribed ? 'etiquette-ok' : ''}">${u.isSubscribed ? 'oui' : 'non'}</span></td>
        <td>${dateLisible(u.subscribedAt)}</td>
        <td>${echapper(u.moyen || '—')}</td>
        <td>${echapper(u.amount === null || u.amount === undefined ? '—' : u.amount)}</td>
        <td class="actions-ligne">
          <button class="mini" data-detail="${echapper(u.userId)}">Détail</button>
          ${
            u.isSubscribed
              ? `<button class="mini mini-danger" data-user="deactivate" data-id="${echapper(u.userId)}">Désactiver</button>`
              : `<button class="mini" data-user="activate" data-id="${echapper(u.userId)}">Activer</button>`
          }
        </td>
      </tr>`,
    ),
  );

  hote.querySelectorAll('[data-detail]').forEach((b) => {
    b.addEventListener('click', () => afficherDetailUtilisateur(b.dataset.detail));
  });
  hote.querySelectorAll('[data-user]').forEach((b) => {
    b.addEventListener('click', async () => {
      const action = b.dataset.user;
      const motif = prompt(
        action === 'activate'
          ? 'Motif de l’activation (visible dans les journaux du backend) :'
          : 'Motif de la désactivation :',
        'support_client',
      );
      if (motif === null) return;
      const corps = action === 'activate' ? { reason: motif.trim() || 'support_client' } : {};
      const r2 = await apiBackend(`/api/admin/user/${encodeURIComponent(b.dataset.id)}/${action}`, 'POST', corps);
      if (r2.success || r2.user || r2.message || r2.ok) {
        message(action === 'activate' ? 'Abonnement activé.' : 'Abonnement désactivé.', 'succes');
        chargerUtilisateurs();
      } else signalerErreur(r2, 'Action sur l’abonnement');
    });
  });
}

async function afficherDetailUtilisateur(userId) {
  const bloc = $('#detail-utilisateur');
  bloc.hidden = false;
  bloc.innerHTML = '<p class="vide">Chargement…</p>';
  const r = await apiBackend(`/api/admin/user/${encodeURIComponent(userId)}`);
  if (!r.user) {
    bloc.innerHTML = '<p class="vide">Détail indisponible.</p>';
    if (r.code) signalerErreur(r, 'Détail utilisateur');
    return;
  }
  const u = r.user;
  bloc.innerHTML = `
    <h3>Détail · <code>${echapper(userId)}</code></h3>
    <pre class="code">${echapper(JSON.stringify(u, null, 2))}</pre>
    <h3 class="espace-haut">Abonnements</h3>
    <pre class="code">${echapper(JSON.stringify(r.subscriptions || [], null, 2))}</pre>
    <h3 class="espace-haut">Derniers paiements</h3>
    <pre class="code">${echapper(JSON.stringify(r.payments || [], null, 2))}</pre>`;
}

$('#bouton-chercher-utilisateurs').addEventListener('click', () => chargerUtilisateurs());
$('#bouton-page-suivante').addEventListener('click', () => chargerUtilisateurs(true));

/* ── Abonnements ──────────────────────────────────────────────────────── */

async function chargerAbonnements() {
  const r = await apiBackend('/api/admin/subscriptions?limit=50');
  const hote = $('#table-abonnements');
  if (!r.subscriptions) {
    hote.innerHTML = '<p class="vide">Liste indisponible.</p>';
    if (r.code) signalerErreur(r, 'Abonnements');
    return;
  }
  hote.innerHTML =
    `<p class="explication">${echapper(r.count || r.subscriptions.length)} abonnement(s).</p>` +
    tableau(
      ['Identifiant', 'Utilisateur', 'Statut', 'Début', 'Fin', 'Montant'],
      r.subscriptions.map(
        (s) => `
        <tr>
          <td><code>${echapper(s.id)}</code></td>
          <td><code>${echapper(s.userId || s.uid || '—')}</code></td>
          <td>${echapper(s.status || (s.isActive ? 'actif' : '—'))}</td>
          <td>${dateLisible(s.createdAt || s.startedAt)}</td>
          <td>${dateLisible(s.expiresAt || s.endDate)}</td>
          <td>${echapper(s.amount === undefined ? '—' : s.amount)}</td>
        </tr>`,
      ),
    );
}

/* ── Paiements ────────────────────────────────────────────────────────── */

async function chargerPaiements() {
  const r = await apiBackend('/api/admin/payments?limit=25');
  const hote = $('#table-paiements');
  if (!r.payments) {
    hote.innerHTML = '<p class="vide">Liste indisponible.</p>';
    if (r.code) signalerErreur(r, 'Paiements');
    return;
  }
  hote.innerHTML =
    `<p class="explication">${echapper(r.count || r.payments.length)} paiement(s).</p>` +
    tableau(
      ['Référence', 'Statut', 'Montant', 'Moyen', 'Utilisateur', 'Date'],
      r.payments.map(
        (p) => `
        <tr>
          <td><code>${echapper(p.tokenPay || p.id || '—')}</code></td>
          <td><span class="etiquette ${p.status === 'paid' ? 'etiquette-ok' : ''}">${echapper(p.status || '—')}</span></td>
          <td>${echapper(p.amount === undefined ? '—' : p.amount)}</td>
          <td>${echapper(p.moyen || p.provider || p.source || '—')}</td>
          <td><code>${echapper(p.userId || p.uid || '—')}</code></td>
          <td>${dateLisible(p.createdAt || p.paidAt || p.updatedAt)}</td>
        </tr>`,
      ),
    );
  if (Array.isArray(r.warnings) && r.warnings.length) {
    hote.insertAdjacentHTML(
      'afterbegin',
      `<p class="bandeau bandeau-avertissement">Avertissements du backend : ${echapper(r.warnings.join(' · '))}</p>`,
    );
  }
}

/* ── Crédits ──────────────────────────────────────────────────────────── */

async function chargerCredits() {
  const r = await apiBackend('/api/admin/credits/payments');
  const hote = $('#table-credits');
  const liste = r.payments || r.items || r.rows || [];
  if (!Array.isArray(liste) || !liste.length) {
    hote.innerHTML = `<p class="vide">${echapper(r.error || 'File vide ou indisponible.')}</p>`;
    if (r.code && r.code !== 'ADMIN_ROUTE_NOT_FOUND') signalerErreur(r, 'Crédits');
    return;
  }
  hote.innerHTML = tableau(
    ['Transaction', 'Statut', 'Montant', 'Utilisateur', 'Créé le', 'Actions'],
    liste.map(
      (c) => `
      <tr>
        <td><code>${echapper(c.txnId || c.id || '—')}</code></td>
        <td>${echapper(c.status || '—')}</td>
        <td>${echapper(c.amount === undefined ? '—' : c.amount)}</td>
        <td><code>${echapper(c.uid || c.userId || '—')}</code></td>
        <td>${dateLisible(c.createdAt)}</td>
        <td class="actions-ligne">
          <button class="mini" data-credit="match" data-id="${echapper(c.txnId || c.id)}">Rapprocher</button>
          <button class="mini mini-danger" data-credit="reject" data-id="${echapper(c.txnId || c.id)}">Rejeter</button>
        </td>
      </tr>`,
    ),
  );
  hote.querySelectorAll('[data-credit]').forEach((b) => {
    b.addEventListener('click', async () => {
      const action = b.dataset.credit;
      const motif = prompt(`Motif (${action === 'match' ? 'rapprochement' : 'rejet'}) :`, '');
      if (motif === null) return;
      const r2 = await apiBackend(
        `/api/admin/credits/payments/${encodeURIComponent(b.dataset.id)}/${action}`,
        'POST',
        { reason: motif.trim(), note: motif.trim() },
      );
      if (r2.success || r2.ok) {
        message('File mise à jour.', 'succes');
        chargerCredits();
      } else signalerErreur(r2, 'Action crédits');
    });
  });
}

$('#bouton-credits').addEventListener('click', chargerCredits);
$('#bouton-credits-balayage').addEventListener('click', async () => {
  if (!confirm('Balayer les crédits expirés ?')) return;
  const r = await apiBackend('/api/admin/credits/reconcile-expired', 'POST', {});
  if (r.success || r.ok) {
    message('Balayage effectué.', 'succes');
    chargerCredits();
  } else signalerErreur(r, 'Balayage');
});

/* ── Maintenance (route attendue, absente du backend aujourd'hui) ─────── */

function versChampDate(iso) {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  const decalage = d.getTimezoneOffset() * 60000;
  return new Date(d.getTime() - decalage).toISOString().slice(0, 16);
}

function depuisChampDate(valeur) {
  return valeur ? new Date(valeur).toISOString() : null;
}

async function chargerMaintenance() {
  const r = await apiBackend('/api/admin/maintenance');
  if (!r.success && r.code === 'ADMIN_ROUTE_NOT_FOUND') {
    bandeauBackend(
      "/api/admin/maintenance n'existe pas encore : la maintenance ne peut pas être " +
        "activée depuis cette page tant que le backend ne l'a pas créée " +
        '(spécification dans docs/PROMPT_BACKEND_ADMIN_MAINTENANCE.md).',
    );
    return;
  }
  if (!r.success && r.code) {
    signalerErreur(r, 'Maintenance');
    return;
  }
  const d = r.data || r;
  $('#maintenance-active').checked = !!d.enabled;
  $('#maintenance-message').value = d.message || '';
  $('#maintenance-debut').value = versChampDate(d.startsAt);
  $('#maintenance-fin').value = versChampDate(d.endsAt);
  const surfaces = Array.isArray(d.blockedSurfaces) ? d.blockedSurfaces : [];
  $$('.surface').forEach((c) => {
    c.checked = surfaces.includes(c.value);
  });
  majEtatMaintenance(!!d.enabled, surfaces, d.updatedAt, d.message);
}

/** Met à jour le bandeau d'état et l'état du bouton « Terminer la maintenance ». */
function majEtatMaintenance(actif, surfaces, updatedAt, texte) {
  const pastille = $('#etat-maintenance');
  const detail = $('#detail-maintenance');
  const bouton = $('#bouton-terminer-maintenance');
  if (!pastille || !bouton) return;
  pastille.textContent = actif ? 'Maintenance active' : 'Service en ligne';
  pastille.className = `etat-maintenance ${actif ? 'etat-actif' : 'etat-ok'}`;
  bouton.disabled = !actif;
  const portee =
    !surfaces || surfaces.length === 0
      ? 'toutes les plateformes'
      : surfaces.map((s) => (s === 'web' ? 'Web' : s === 'ios' ? 'iOS' : 'Android')).join(', ');
  const parties = [];
  if (actif) parties.push(`affichée sur ${portee}`);
  if (texte) parties.push(`« ${texte} »`);
  if (updatedAt) parties.push(`mise à jour le ${dateLisible(updatedAt)}`);
  detail.textContent = parties.join(' · ');
}

/** Fin de maintenance : un seul geste, confirmation incluse. */
$('#bouton-terminer-maintenance').addEventListener('click', async () => {
  const bouton = $('#bouton-terminer-maintenance');
  const accord = window.confirm(
    'Terminer la maintenance ?\n\nL’application mobile et le site redeviennent accessibles immédiatement et le message affiché est effacé.',
  );
  if (!accord) return;
  bouton.disabled = true;
  const libelle = bouton.textContent;
  bouton.textContent = 'Fin en cours…';
  try {
    const r = await apiBackend('/api/admin/maintenance', 'PUT', {
      enabled: false,
      message: '',
      startsAt: null,
      endsAt: null,
      blockedSurfaces: [],
    });
    if (r.success) {
      message('Maintenance terminée : le service est de nouveau accessible.', 'succes');
      await chargerMaintenance();
    } else if (r.code === 'ADMIN_ROUTE_NOT_FOUND' || r.statut === 404) {
      bandeauBackend('La route PUT /api/admin/maintenance n’existe pas côté backend.');
      bouton.disabled = false;
    } else {
      signalerErreur(r, 'Fin de la maintenance');
      bouton.disabled = false;
    }
  } finally {
    bouton.textContent = libelle;
  }
});

$('#bouton-recharger-maintenance').addEventListener('click', chargerMaintenance);

$('#formulaire-maintenance').addEventListener('submit', async (e) => {
  e.preventDefault();
  const texte = $('#maintenance-message').value.trim();
  if (texte.length > 400) return message('Message trop long (400 caractères max).');
  const debut = $('#maintenance-debut').value;
  const fin = $('#maintenance-fin').value;
  if (debut && fin && new Date(fin) <= new Date(debut)) {
    return message('La fin prévue doit être postérieure au début.');
  }
  if ($('#maintenance-active').checked && !texte) {
    return message('Renseignez le message affiché aux utilisateurs.');
  }
  const r = await apiBackend('/api/admin/maintenance', 'PUT', {
    enabled: $('#maintenance-active').checked,
    message: texte,
    startsAt: depuisChampDate(debut),
    endsAt: depuisChampDate(fin),
    blockedSurfaces: $$('.surface').filter((c) => c.checked).map((c) => c.value),
  });
  if (r.success) {
    message('Maintenance enregistrée.', 'succes');
    majEtatMaintenance(
      $('#maintenance-active').checked,
      $$('.surface').filter((c) => c.checked).map((c) => c.value),
      new Date().toISOString(),
      texte,
    );
  } else if (r.code === 'ADMIN_ROUTE_NOT_FOUND' || r.statut === 404) {
    bandeauBackend(
      "Enregistrement impossible : la route PUT /api/admin/maintenance n'existe pas " +
        'encore côté backend. Le formulaire est prêt et fonctionnera dès sa mise en service.',
    );
  } else signalerErreur(r, 'Enregistrement de la maintenance');
});

/* ── Annonces (route attendue) ────────────────────────────────────────── */

async function chargerAnnonces() {
  const r = await apiBackend('/api/admin/announcements?limit=25');
  const hote = $('#liste-annonces');
  if (!r.success && r.code === 'ADMIN_ROUTE_NOT_FOUND') {
    hote.innerHTML =
      '<p class="vide">Route /api/admin/announcements absente du backend : les annonces ne peuvent pas encore être publiées.</p>';
    return;
  }
  const items = (r.data && r.data.items) || r.items || [];
  hote.innerHTML = tableau(
    ['Titre', 'Niveau', 'État', 'Créée le'],
    items.map((a) => [
      `<td><strong>${echapper(a.title)}</strong><br><span class="etiquette">${echapper(String(a.message || '').slice(0, 90))}</span></td>`,
      `<td>${echapper(a.level)}</td>`,
      `<td><span class="etiquette ${a.active ? 'etiquette-ok' : ''}">${a.active ? 'publiée' : 'brouillon'}</span></td>`,
      `<td>${dateLisible(a.createdAt)}</td>`,
    ]),
  );
}

$('#bouton-lister-annonces').addEventListener('click', chargerAnnonces);

$('#formulaire-annonce').addEventListener('submit', async (e) => {
  e.preventDefault();
  const titre = $('#annonce-titre').value.trim();
  const texte = $('#annonce-message').value.trim();
  if (!titre || !texte) return message('Titre et message sont obligatoires.');
  const r = await apiBackend('/api/admin/announcements', 'POST', {
    title: titre,
    message: texte,
    level: $('#annonce-niveau').value,
    active: $('#annonce-active').checked,
    startsAt: null,
    endsAt: null,
  });
  if (r.success) {
    message('Annonce créée.', 'succes');
    $('#formulaire-annonce').reset();
    $('#annonce-active').checked = true;
    chargerAnnonces();
  } else if (r.code === 'ADMIN_ROUTE_NOT_FOUND' || r.statut === 404) {
    bandeauBackend(
      "Publication impossible : /api/admin/announcements n'existe pas encore côté backend. " +
        'Le formulaire fonctionnera dès sa mise en service.',
    );
  } else signalerErreur(r, 'Création de l’annonce');
});

/* ── Démarrage ────────────────────────────────────────────────────────── */

verifierSession().catch(() => {
  $('#erreur-connexion').textContent = 'Impossible de joindre le service.';
  $('#erreur-connexion').hidden = false;
  basculerConnexion(false);
});

setInterval(async () => {
  if (!etat.authentifie) return;
  const r = await appelApi('/api/console-session').catch(() => null);
  if (r && r.data && !r.data.authenticated) basculerConnexion(false);
}, 120000);


window.addEventListener('error', (e) => journal(`erreur page : ${e.message || 'inconnue'}`));
window.addEventListener('unhandledrejection', (e) => {
  const motif = e && e.reason && e.reason.message ? e.reason.message : 'inconnu';
  journal(`promesse rejetée : ${motif}`);
});

/* Marqueur de version : si ce texte n'apparaît pas en pied de page, le
   navigateur exécute une ancienne copie et il faut forcer le rechargement. */
if ($('#pied-version')) $('#pied-version').textContent = `v${VERSION_CONSOLE}`;
if ($('#version-connexion')) $('#version-connexion').textContent = `v${VERSION_CONSOLE}`;
journal(`page chargée v${VERSION_CONSOLE}`);
