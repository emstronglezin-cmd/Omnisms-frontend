'use strict';

/**
 * Tests de l'écran de maintenance de la PWA.
 * Exécution : `node --test public/test/maintenance.test.js`
 *
 * Aucun réseau : `fetch` est simulé dans chaque cas.
 */

const test = require('node:test');
const assert = require('node:assert/strict');

global.window = global;
require('../maintenance.js');
const M = global.OmniSmsMaintenance;

const REPONSE_ACTIVE = {
  maintenance: {
    enabled: true,
    message: 'Mise à jour des serveurs, retour vers 14 h.',
    startsAt: null,
    endsAt: '2026-12-24T14:00:00.000Z',
    blockedSurfaces: [],
  },
};

const REPONSE_INACTIVE = {
  maintenance: { enabled: false, message: '', startsAt: null, endsAt: null, blockedSurfaces: [] },
};

/* ── Interprétation ───────────────────────────────────────────────────── */

test('une maintenance désactivée ne bloque rien', () => {
  assert.equal(M.interpreter(REPONSE_INACTIVE, 'web').actif, false);
});

test('une maintenance active bloque le web avec son message', () => {
  const e = M.interpreter(REPONSE_ACTIVE, 'web');
  assert.equal(e.actif, true);
  assert.match(e.message, /Mise à jour des serveurs/);
  assert.equal(e.fin, '2026-12-24T14:00:00.000Z');
});

test('une réponse absente ou mal formée ne bloque rien (échec ouvert)', () => {
  assert.equal(M.interpreter(null, 'web').actif, false);
  assert.equal(M.interpreter(undefined, 'web').actif, false);
  assert.equal(M.interpreter({}, 'web').actif, false);
  assert.equal(M.interpreter({ maintenance: null }, 'web').actif, false);
  assert.equal(M.interpreter({ maintenance: 'oui' }, 'web').actif, false);
});

test('blockedSurfaces respecte les plateformes visées', () => {
  const seulementMobile = {
    maintenance: { enabled: true, message: 'Mobile seulement', blockedSurfaces: ['android', 'ios'] },
  };
  assert.equal(M.interpreter(seulementMobile, 'web').actif, false);
  assert.equal(M.interpreter(seulementMobile, 'android').actif, true);

  const seulementWeb = {
    maintenance: { enabled: true, message: 'Web seulement', blockedSurfaces: ['web'] },
  };
  assert.equal(M.interpreter(seulementWeb, 'web').actif, true);
  assert.equal(M.interpreter(seulementWeb, 'ios').actif, false);
});

test('un message vide reçoit un texte par défaut', () => {
  const e = M.interpreter({ maintenance: { enabled: true, message: '   ' } }, 'web');
  assert.equal(e.actif, true);
  assert.match(e.message, /momentanément indisponible/);
});

test('un message trop long est tronqué à 400 caractères', () => {
  const e = M.interpreter({ maintenance: { enabled: true, message: 'x'.repeat(900) } }, 'web');
  assert.equal(e.message.length, 400);
});

/* ── Chargement réseau ────────────────────────────────────────────────── */

test('charger renvoie le JSON quand le serveur répond', async () => {
  const charge = await M.charger(async () => ({ ok: true, json: async () => REPONSE_ACTIVE }));
  assert.equal(charge.maintenance.enabled, true);
});

test('charger renvoie null sur erreur réseau, sur 404 et sur JSON invalide', async () => {
  assert.equal(await M.charger(async () => { throw new Error('réseau'); }), null);
  assert.equal(await M.charger(async () => ({ ok: false, json: async () => ({}) })), null);
  assert.equal(
    await M.charger(async () => ({
      ok: true,
      json: async () => {
        throw new Error('JSON invalide');
      },
    })),
    null,
  );
});

test('charger appelle bien /api/status', async () => {
  let url = null;
  await M.charger(async (cible) => {
    url = cible;
    return { ok: true, json: async () => REPONSE_INACTIVE };
  });
  assert.equal(url, 'https://omnisms-backend.onrender.com/api/status');
});

/* ── Rendu ────────────────────────────────────────────────────────────── */

test('le rendu est échappé (pas d’injection HTML depuis le serveur)', () => {
  const html = M.rendre({
    actif: true,
    message: '<img src=x onerror="alert(1)">',
    fin: null,
  });
  assert.ok(!html.includes('<img src=x'));
  assert.match(html, /&lt;img src=x/);
});

test('le rendu contient le message, un bouton et le lien de politique', () => {
  const html = M.rendre({ actif: true, message: 'Retour vers 14 h.', fin: '2026-12-24T14:00:00.000Z' });
  assert.match(html, /Retour vers 14 h\./);
  assert.match(html, /maintenance-reessayer/);
  assert.match(html, /\/privacy-policy/);
  assert.match(html, /Retour prévu/);
});

/* ── Décision de démarrage ────────────────────────────────────────────── */

function fauxDocument() {
  const elements = {};
  const body = {
    classList: { ajoutee: [], add(c) { this.ajoutee.push(c); } },
    appendChild(el) { elements[el.id] = el; },
  };
  return {
    body,
    elements,
    getElementById(id) {
      return elements[id] || null;
    },
    createElement() {
      return {
        id: '',
        className: '',
        innerHTML: '',
        addEventListener() {},
      };
    },
  };
}

test('verifierAuDemarrage affiche l’écran quand la maintenance est active', async () => {
  const doc = fauxDocument();
  const bloque = await M.verifierAuDemarrage({
    document: doc,
    fetch: async () => ({ ok: true, json: async () => REPONSE_ACTIVE }),
  });
  assert.equal(bloque, true);
  assert.ok(doc.elements['ecran-maintenance']);
  assert.match(doc.elements['ecran-maintenance'].innerHTML, /Maintenance en cours/);
  assert.deepEqual(doc.body.classList.ajoutee, ['maintenance-active']);
});

test('verifierAuDemarrage laisse passer quand le serveur est muet', async () => {
  const doc = fauxDocument();
  const bloque = await M.verifierAuDemarrage({
    document: doc,
    fetch: async () => {
      throw new Error('injoignable');
    },
  });
  assert.equal(bloque, false);
  assert.equal(doc.elements['ecran-maintenance'], undefined);
});

test('verifierAuDemarrage laisse passer quand la route renvoie 404', async () => {
  const doc = fauxDocument();
  const bloque = await M.verifierAuDemarrage({
    document: doc,
    fetch: async () => ({ ok: false, status: 404, json: async () => ({}) }),
  });
  assert.equal(bloque, false);
});
