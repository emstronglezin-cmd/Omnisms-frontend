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
 */

const $ = (sel) => document.querySelector(sel);
const $$ = (sel) => Array.from(document.querySelectorAll(sel));

const CLE_STORAGE = 'omnisms_console_key';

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

const etat = {
  authentifie: false,
  backendConfigure: false,
  section: 'vue',
};

/* ── Appels ───────────────────────────────────────────────────────────── */

async function appelApi(chemin, options = {}) {
  const reponse = await fetch(chemin, {
    method: options.method || 'GET',
    credentials: 'same-origin',
    headers: {
      'Content-Type': 'application/json',
      'X-Admin-Request': '1',
      'X-Console-Key': lireCle(),
    },
    body: options.body ? JSON.stringify(options.body) : undefined,
  });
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
  }, 6000);
}

function signalerErreur(reponse, contexte) {
  if (reponse.code === 'BACKEND_NOT_CONFIGURED' || reponse.code === 'BACKEND_UNREACHABLE') {
    afficherBandeauBackend(reponse.message);
    return;
  }
  if (reponse.statut === 404) {
    message(`${contexte} : route absente du backend (404).`, 'erreur');
    return;
  }
  message(`${contexte} : ${reponse.message || reponse.code || 'échec'}`, 'erreur');
}

function afficherBandeauBackend(texte) {
  const bandeau = $('#bandeau-backend');
  bandeau.textContent =
    texte ||
    "L'API d'administration du backend n'est pas encore disponible. Voir docs/PROMPT_BACKEND_ADMIN_MAINTENANCE.md.";
  bandeau.hidden = false;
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
  const d = new Date(valeur);
  return Number.isNaN(d.getTime()) ? echapper(valeur) : d.toLocaleString('fr-FR');
}

function tableau(entetes, lignes) {
  if (!lignes.length) return '<p class="vide">Aucun élément.</p>';
  const th = entetes.map((e) => `<th>${echapper(e)}</th>`).join('');
  const tr = lignes.map((l) => `<tr>${l.join('')}</tr>`).join('');
  return `<table><thead><tr>${th}</tr></thead><tbody>${tr}</tbody></table>`;
}

/* ── Connexion ────────────────────────────────────────────────────────── */

function basculerConnexion(authentifie) {
  etat.authentifie = authentifie;
  $('#ecran-connexion').hidden = authentifie;
  $('#ecran-console').hidden = !authentifie;
  if (authentifie) chargerSection(etat.section);
  else $('#champ-mot-de-passe').focus();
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
  etat.backendConfigure = !!d.backendConfigure;
  majBadgeBackend(d.backendConfigure, d.configured);

  // Cookie valide mais clé de console absente (page rechargée, onglet rouvert) :
  // le relais refuserait les appels, on redemande donc le mot de passe.
  const authentifie = !!d.authenticated && !!lireCle();
  if (!!d.authenticated && !lireCle()) {
    await appelApi('/api/console-logout', { method: 'POST' });
  }
  basculerConnexion(authentifie);
  if (d.authenticated && d.expiresAt) {
    $('#pied-session').textContent = `Session valable jusqu'à ${dateLisible(d.expiresAt)}`;
  }
}

function majBadgeBackend(configure, adminConfigure) {
  const badge = $('#etat-backend');
  if (!adminConfigure) {
    badge.textContent = 'Admin : non configuré';
    badge.className = 'badge badge-ko';
  } else if (!configure) {
    badge.textContent = 'API : non configurée';
    badge.className = 'badge badge-neutre';
  } else {
    badge.textContent = 'API : configurée';
    badge.className = 'badge badge-ok';
  }
}

$('#formulaire-connexion').addEventListener('submit', async (e) => {
  e.preventDefault();
  const bouton = $('#bouton-connexion');
  const erreur = $('#erreur-connexion');
  const motDePasse = $('#champ-mot-de-passe').value;
  erreur.hidden = true;
  bouton.disabled = true;
  try {
    const r = await appelApi('/api/console-login', { method: 'POST', body: { password: motDePasse } });
    if (r.success) {
      $('#champ-mot-de-passe').value = '';
      if (r.data && r.data.consoleKey) ecrireCle(r.data.consoleKey);
      basculerConnexion(true);
      await verifierSession();
    } else {
      erreur.textContent = r.message || 'Connexion impossible.';
      erreur.hidden = false;
    }
  } catch {
    erreur.textContent = 'Réseau indisponible.';
    erreur.hidden = false;
  } finally {
    bouton.disabled = false;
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
    maintenance: chargerMaintenance,
    annonces: chargerAnnonces,
    utilisateurs: () => chargerUtilisateurs(),
    organisations: () => chargerOrganisations(),
    abonnements: () => chargerAbonnements(),
    journal: chargerJournal,
  };
  (actions[section] || chargerVue)();
}

/* ── Vue d'ensemble ───────────────────────────────────────────────────── */

async function chargerVue() {
  const r = await apiBackend('/api/admin/overview');
  const hote = $('#cartes-vue');
  if (!r.success) {
    hote.innerHTML = '<p class="vide">Statistiques indisponibles pour le moment.</p>';
    if (r.statut !== 404) signalerErreur(r, 'Vue d\'ensemble');
    else afficherBandeauBackend();
  } else {
    const d = r.data || {};
    const compteurs = d.counts || {};
    const cartes = [
      ['Utilisateurs', compteurs.users],
      ['Organisations', compteurs.organizations],
      ['Abonnés Premium', compteurs.premiumUsers],
      ['Messages aujourd’hui', compteurs.messagesToday],
      ['Base de données', d.database && d.database.ok ? 'OK' : 'À vérifier'],
      ['Version', d.version],
    ];
    hote.innerHTML = cartes
      .map(
        ([libelle, valeur]) =>
          `<div class="carte"><div class="carte-valeur">${echapper(valeur === undefined ? '—' : valeur)}</div><div class="carte-libelle">${echapper(libelle)}</div></div>`,
      )
      .join('');
  }

  const statut = await apiBackend('/api/admin/maintenance');
  $('#apercu-status').textContent = statut.success
    ? JSON.stringify(statut.data, null, 2)
    : 'État public indisponible (route /api/admin/maintenance).';
}

/* ── Maintenance ──────────────────────────────────────────────────────── */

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
  if (!r.success) {
    if (r.statut === 404) afficherBandeauBackend();
    else signalerErreur(r, 'Maintenance');
    return;
  }
  const d = r.data || {};
  $('#maintenance-active').checked = !!d.enabled;
  $('#maintenance-message').value = d.message || '';
  $('#maintenance-debut').value = versChampDate(d.startsAt);
  $('#maintenance-fin').value = versChampDate(d.endsAt);
  const surfaces = Array.isArray(d.blockedSurfaces) ? d.blockedSurfaces : [];
  $$('.surface').forEach((c) => {
    c.checked = surfaces.includes(c.value);
  });
}

$('#bouton-recharger-maintenance').addEventListener('click', chargerMaintenance);

$('#formulaire-maintenance').addEventListener('submit', async (e) => {
  e.preventDefault();
  const messageSaisi = $('#maintenance-message').value.trim();
  if (messageSaisi.length > 400) return message('Message trop long (400 caractères max).');
  const debut = $('#maintenance-debut').value;
  const fin = $('#maintenance-fin').value;
  if (debut && fin && new Date(fin) <= new Date(debut)) {
    return message('La fin prévue doit être postérieure au début.');
  }
  if ($('#maintenance-active').checked && !messageSaisi) {
    return message('Renseignez le message affiché aux utilisateurs.');
  }
  const corps = {
    enabled: $('#maintenance-active').checked,
    message: messageSaisi,
    startsAt: depuisChampDate(debut),
    endsAt: depuisChampDate(fin),
    blockedSurfaces: $$('.surface').filter((c) => c.checked).map((c) => c.value),
  };
  const r = await apiBackend('/api/admin/maintenance', 'PUT', corps);
  if (r.success) message('Maintenance enregistrée.', 'succes');
  else signalerErreur(r, 'Enregistrement de la maintenance');
});

/* ── Annonces ─────────────────────────────────────────────────────────── */

async function chargerAnnonces() {
  const r = await apiBackend('/api/admin/announcements?limit=25&page=1');
  const hote = $('#liste-annonces');
  if (!r.success) {
    hote.innerHTML = '<p class="vide">Annonces indisponibles.</p>';
    if (r.statut === 404) afficherBandeauBackend();
    return;
  }
  const items = (r.data && r.data.items) || [];
  hote.innerHTML = tableau(
    ['Titre', 'Niveau', 'État', 'Créée le', 'Actions'],
    items.map((a) => [
      `<td><strong>${echapper(a.title)}</strong><br><span class="etiquette">${echapper(String(a.message || '').slice(0, 90))}</span></td>`,
      `<td>${echapper(a.level)}</td>`,
      `<td><span class="etiquette ${a.active ? 'etiquette-ok' : ''}">${a.active ? 'publiée' : 'brouillon'}</span></td>`,
      `<td>${dateLisible(a.createdAt)}</td>`,
      `<td class="actions-ligne">
        <button class="mini" data-annonce-basculer="${echapper(a.id)}" data-actif="${a.active}">${a.active ? 'Dépublier' : 'Publier'}</button>
        <button class="mini mini-danger" data-annonce-supprimer="${echapper(a.id)}">Supprimer</button>
      </td>`,
    ]),
  );
  hote.querySelectorAll('[data-annonce-basculer]').forEach((b) => {
    b.addEventListener('click', async () => {
      const r2 = await apiBackend(`/api/admin/announcements/${b.dataset.annonceBasculer}`, 'PATCH', {
        active: b.dataset.actif !== 'true',
      });
      if (r2.success) chargerAnnonces();
      else signalerErreur(r2, 'Publication de l\'annonce');
    });
  });
  hote.querySelectorAll('[data-annonce-supprimer]').forEach((b) => {
    b.addEventListener('click', async () => {
      if (!confirm('Supprimer définitivement cette annonce ?')) return;
      const r2 = await apiBackend(`/api/admin/announcements/${b.dataset.annonceSupprimer}`, 'DELETE');
      if (r2.success) chargerAnnonces();
      else signalerErreur(r2, 'Suppression de l\'annonce');
    });
  });
}

$('#bouton-annuler-annonce').addEventListener('click', () => {
  $('#formulaire-annonce').reset();
  $('#annonce-id').value = '';
  $('#annonce-active').checked = true;
});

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
  } else signalerErreur(r, 'Création de l\'annonce');
});

/* ── Utilisateurs ─────────────────────────────────────────────────────── */

async function chargerUtilisateurs(recherche) {
  const q = recherche !== undefined ? recherche : $('#recherche-utilisateurs').value;
  const r = await apiBackend(`/api/admin/users?page=1&limit=25&search=${encodeURIComponent(q || '')}`);
  const hote = $('#table-utilisateurs');
  if (!r.success) {
    hote.innerHTML = '<p class="vide">Liste indisponible.</p>';
    if (r.statut === 404) afficherBandeauBackend();
    return;
  }
  const items = (r.data && r.data.items) || [];
  hote.innerHTML = tableau(
    ['Utilisateur', 'Organisations', 'Abonnement', 'Inscrit le', 'Actions'],
    items.map((u) => [
      `<td><strong>${echapper(u.name || u.id)}</strong><br><span class="etiquette">${echapper(u.phone || u.email || '')}</span>${
        u.suspended ? ' <span class="etiquette etiquette-ko">suspendu</span>' : ''
      }</td>`,
      `<td>${echapper(u.organizationCount === undefined ? '—' : u.organizationCount)}</td>`,
      `<td>${echapper(u.subscription && u.subscription.plan ? u.subscription.plan : '—')}</td>`,
      `<td>${dateLisible(u.createdAt)}</td>`,
      `<td class="actions-ligne">
        <button class="mini" data-user-action="revoke_sessions" data-id="${echapper(u.id)}">Déconnecter</button>
        <button class="mini ${u.suspended ? '' : 'mini-danger'}" data-user-action="${u.suspended ? 'reactivate' : 'suspend'}" data-id="${echapper(u.id)}">${u.suspended ? 'Réactiver' : 'Suspendre'}</button>
        <button class="mini mini-danger" data-user-delete="${echapper(u.id)}">Supprimer</button>
      </td>`,
    ]),
  );
  hote.querySelectorAll('[data-user-action]').forEach((b) => {
    b.addEventListener('click', async () => {
      const action = b.dataset.userAction;
      if (action === 'suspend' && !confirm('Suspendre ce compte ? Il ne pourra plus se connecter.')) return;
      const r2 = await apiBackend(`/api/admin/users/${b.dataset.id}`, 'PATCH', { action });
      if (r2.success) {
        message('Action appliquée.', 'succes');
        chargerUtilisateurs();
      } else signalerErreur(r2, 'Action sur le compte');
    });
  });
  hote.querySelectorAll('[data-user-delete]').forEach((b) => {
    b.addEventListener('click', async () => {
      if (!confirm('Supprimer définitivement ce compte et ses données ?')) return;
      const r2 = await apiBackend(`/api/admin/users/${b.dataset.userDelete}`, 'DELETE', {
        confirm: b.dataset.userDelete,
      });
      if (r2.success) {
        message('Compte supprimé.', 'succes');
        chargerUtilisateurs();
      } else signalerErreur(r2, 'Suppression du compte');
    });
  });
}

$('#bouton-chercher-utilisateurs').addEventListener('click', () => chargerUtilisateurs());
$('#recherche-utilisateurs').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') {
    e.preventDefault();
    chargerUtilisateurs();
  }
});

/* ── Organisations ────────────────────────────────────────────────────── */

async function chargerOrganisations(recherche) {
  const q = recherche !== undefined ? recherche : $('#recherche-organisations').value;
  const r = await apiBackend(`/api/admin/organizations?page=1&limit=25&search=${encodeURIComponent(q || '')}`);
  const hote = $('#table-organisations');
  if (!r.success) {
    hote.innerHTML = '<p class="vide">Liste indisponible.</p>';
    if (r.statut === 404) afficherBandeauBackend();
    return;
  }
  const items = (r.data && r.data.items) || [];
  hote.innerHTML = tableau(
    ['Organisation', 'Membres', 'Propriétaire', 'Créée le', 'Actions'],
    items.map((o) => [
      `<td><strong>${echapper(o.name)}</strong>${o.disabled ? ' <span class="etiquette etiquette-ko">désactivée</span>' : ''}</td>`,
      `<td>${echapper(o.memberCount === undefined ? '—' : o.memberCount)}</td>`,
      `<td>${echapper(o.ownerName || o.ownerId || '—')}</td>`,
      `<td>${dateLisible(o.createdAt)}</td>`,
      `<td class="actions-ligne">
        <button class="mini" data-org-action="${o.disabled ? 'enable' : 'disable'}" data-id="${echapper(o.id)}">${o.disabled ? 'Réactiver' : 'Désactiver'}</button>
        <button class="mini" data-org-rename="${echapper(o.id)}" data-nom="${echapper(o.name)}">Renommer</button>
      </td>`,
    ]),
  );
  hote.querySelectorAll('[data-org-action]').forEach((b) => {
    b.addEventListener('click', async () => {
      const r2 = await apiBackend(`/api/admin/organizations/${b.dataset.id}`, 'PATCH', {
        action: b.dataset.orgAction,
      });
      if (r2.success) chargerOrganisations();
      else signalerErreur(r2, 'Action sur l\'organisation');
    });
  });
  hote.querySelectorAll('[data-org-rename]').forEach((b) => {
    b.addEventListener('click', async () => {
      const nouveau = prompt('Nouveau nom de l’organisation :', b.dataset.nom || '');
      if (!nouveau) return;
      const r2 = await apiBackend(`/api/admin/organizations/${b.dataset.orgRename}`, 'PATCH', {
        action: 'rename',
        name: nouveau.trim(),
      });
      if (r2.success) chargerOrganisations();
      else signalerErreur(r2, 'Renommage');
    });
  });
}

$('#bouton-chercher-organisations').addEventListener('click', () => chargerOrganisations());
$('#recherche-organisations').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') {
    e.preventDefault();
    chargerOrganisations();
  }
});

/* ── Abonnements ──────────────────────────────────────────────────────── */

async function chargerAbonnements(recherche) {
  const q = recherche !== undefined ? recherche : $('#recherche-abonnements').value;
  const r = await apiBackend(`/api/admin/subscriptions?page=1&limit=25&search=${encodeURIComponent(q || '')}`);
  const hote = $('#table-abonnements');
  if (!r.success) {
    hote.innerHTML = '<p class="vide">Liste indisponible.</p>';
    if (r.statut === 404) afficherBandeauBackend();
    return;
  }
  const items = (r.data && r.data.items) || [];
  hote.innerHTML = tableau(
    ['Abonné', 'Formule', 'Expire le', 'Actions'],
    items.map((s) => [
      `<td><strong>${echapper(s.userName || s.userId)}</strong><br><span class="etiquette">${echapper(s.phone || '')}</span></td>`,
      `<td><span class="etiquette ${s.plan === 'premium' ? 'etiquette-ok' : ''}">${echapper(s.plan || 'free')}</span></td>`,
      `<td>${dateLisible(s.expiresAt)}</td>`,
      `<td class="actions-ligne">
        <button class="mini" data-sub-extend="${echapper(s.userId)}">Prolonger 30 j</button>
        <button class="mini mini-danger" data-sub-revoke="${echapper(s.userId)}">Révoquer</button>
      </td>`,
    ]),
  );
  hote.querySelectorAll('[data-sub-extend]').forEach((b) => {
    b.addEventListener('click', async () => {
      const motif = prompt('Motif de la prolongation (10 caractères minimum) :', '');
      if (motif === null) return;
      if (motif.trim().length < 10) return message('Motif trop court (10 caractères minimum).');
      const r2 = await apiBackend(`/api/admin/subscriptions/${b.dataset.subExtend}/extend`, 'POST', {
        days: 30,
        reason: motif.trim(),
      });
      if (r2.success) {
        message('Abonnement prolongé.', 'succes');
        chargerAbonnements();
      } else signalerErreur(r2, 'Prolongation');
    });
  });
  hote.querySelectorAll('[data-sub-revoke]').forEach((b) => {
    b.addEventListener('click', async () => {
      const motif = prompt('Motif de la révocation (10 caractères minimum) :', '');
      if (motif === null) return;
      if (motif.trim().length < 10) return message('Motif trop court (10 caractères minimum).');
      if (!confirm('Révoquer cet abonnement ?')) return;
      const r2 = await apiBackend(`/api/admin/subscriptions/${b.dataset.subRevoke}/revoke`, 'POST', {
        reason: motif.trim(),
      });
      if (r2.success) {
        message('Abonnement révoqué.', 'succes');
        chargerAbonnements();
      } else signalerErreur(r2, 'Révocation');
    });
  });
}

$('#bouton-chercher-abonnements').addEventListener('click', () => chargerAbonnements());
$('#recherche-abonnements').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') {
    e.preventDefault();
    chargerAbonnements();
  }
});

/* ── Journal ──────────────────────────────────────────────────────────── */

async function chargerJournal() {
  const r = await apiBackend('/api/admin/audit?page=1&limit=50');
  const hote = $('#table-journal');
  if (!r.success) {
    hote.innerHTML = '<p class="vide">Journal indisponible.</p>';
    if (r.statut === 404) afficherBandeauBackend();
    return;
  }
  const items = (r.data && r.data.items) || [];
  hote.innerHTML = tableau(
    ['Date', 'Action', 'Cible', 'Détail'],
    items.map((a) => [
      `<td>${dateLisible(a.createdAt)}</td>`,
      `<td><span class="etiquette">${echapper(a.action)}</span></td>`,
      `<td>${echapper(a.target || '—')}</td>`,
      `<td><span class="code" style="padding:6px 8px;display:inline-block">${echapper(JSON.stringify(a.payload || {}).slice(0, 160))}</span></td>`,
    ]),
  );
}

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
