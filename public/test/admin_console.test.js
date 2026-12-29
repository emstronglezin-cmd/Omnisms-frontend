'use strict';

/**
 * Tests des fonctions serverless de la console d'administration.
 *
 * Exécution : `node --test public/test/admin_console.test.js`
 *
 * Aucun réseau, aucun déploiement : les fonctions sont appelées directement avec
 * des objets `req`/`res` simulés, exactement comme Vercel le fait.
 */

const test = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const { EventEmitter } = require('node:events');

process.env.ADMIN_SESSION_SECRET = crypto.randomBytes(32).toString('hex');

const L = require('../../api/_lib.js');
const login = require('../../api/console-login.js');
const logout = require('../../api/console-logout.js');
const session = require('../../api/console-session.js');
const proxy = require('../../api/console-proxy.js');

const MOT_DE_PASSE = 'MotDePasse-Test-2026!';

function hacher(motDePasse) {
  const sel = crypto.randomBytes(16);
  const empreinte = crypto.scryptSync(motDePasse, sel, 64, { N: 16384, r: 8, p: 1 });
  return `scrypt$${sel.toString('base64')}$${empreinte.toString('base64')}`;
}

process.env.ADMIN_PASSWORD_HASH = hacher(MOT_DE_PASSE);

function requete({ method = 'POST', body = {}, headers = {} } = {}) {
  const req = new EventEmitter();
  req.method = method;
  req.body = body;
  req.headers = { host: 'admin.exemple.test', 'x-forwarded-for': '203.0.113.7', ...headers };
  req.socket = { remoteAddress: '203.0.113.7' };
  return req;
}

function reponse() {
  const res = new EventEmitter();
  res.statusCode = 200;
  res.headers = {};
  res.corps = null;
  res.setHeader = (nom, valeur) => {
    res.headers[nom.toLowerCase()] = valeur;
  };
  res.end = (corps) => {
    res.corps = corps ? JSON.parse(corps) : null;
  };
  return res;
}

function cookieDe(res) {
  const brut = res.headers['set-cookie'] || '';
  return brut.split(';')[0];
}

/** Clé de console remise à la connexion (conservée côté page en sessionStorage). */
function cleDe(res) {
  return (res.corps && res.corps.data && res.corps.data.consoleKey) || '';
}

/* ── Outils ───────────────────────────────────────────────────────────── */

test('verifierMotDePasse accepte le bon mot de passe et refuse les autres', () => {
  assert.equal(L.verifierMotDePasse(MOT_DE_PASSE, process.env.ADMIN_PASSWORD_HASH), true);
  assert.equal(L.verifierMotDePasse('mauvais', process.env.ADMIN_PASSWORD_HASH), false);
  assert.equal(L.verifierMotDePasse('', process.env.ADMIN_PASSWORD_HASH), false);
  assert.equal(L.verifierMotDePasse(MOT_DE_PASSE, 'format-invalide'), false);
});

test('cheminAdminValide n’accepte que les routes /api/admin', () => {
  assert.equal(L.cheminAdminValide('/api/admin/users'), true);
  assert.equal(L.cheminAdminValide('/api/admin/maintenance'), true);
  assert.equal(L.cheminAdminValide('/api/admin/subscriptions/u1/extend'), true);
  assert.equal(L.cheminAdminValide('/api/admin/audit?page=2'), true);
  // Hors périmètre, ou tentative de sortie du préfixe.
  assert.equal(L.cheminAdminValide('/api/messages'), false);
  assert.equal(L.cheminAdminValide('/api/admin/../me'), false);
  assert.equal(L.cheminAdminValide('https://exemple.test/api/admin/users'), false);
  assert.equal(L.cheminAdminValide('//exemple.test/api/admin/users'), false);
  assert.equal(L.cheminAdminValide('/api/admin/évenements'), false);
});

test('signer et verifierJeton : un jeton modifié est refusé', () => {
  const jeton = L.signer({ sub: 'admin', exp: Math.floor(Date.now() / 1000) + 60 });
  assert.ok(jeton);
  assert.equal(L.verifierJeton(jeton).sub, 'admin');
  assert.equal(L.verifierJeton(jeton.slice(0, -2) + 'aa'), null);
  assert.equal(L.verifierJeton('n’importe quoi'), null);
  const expire = L.signer({ sub: 'admin', exp: Math.floor(Date.now() / 1000) - 10 });
  assert.equal(L.verifierJeton(expire), null);
  const mauvaisSujet = L.signer({ sub: 'utilisateur', exp: Math.floor(Date.now() / 1000) + 60 });
  assert.equal(L.verifierJeton(mauvaisSujet), null);
});

/* ── Connexion ────────────────────────────────────────────────────────── */

test('POST /api/console-login refuse une méthode autre que POST', async () => {
  const res = reponse();
  await login(requete({ method: 'GET' }), res);
  assert.equal(res.statusCode, 405);
});

test('POST /api/console-login refuse une origine étrangère', async () => {
  const res = reponse();
  await login(requete({ body: { password: MOT_DE_PASSE }, headers: { origin: 'https://mechant.test' } }), res);
  assert.equal(res.statusCode, 403);
  assert.equal(res.corps.code, 'ORIGIN_REFUSED');
});

test('POST /api/console-login délivre un cookie HttpOnly avec le bon mot de passe', async () => {
  const res = reponse();
  await login(requete({ body: { password: MOT_DE_PASSE }, headers: { 'x-forwarded-for': '198.51.100.1' } }), res);
  assert.equal(res.statusCode, 200);
  assert.equal(res.corps.success, true);
  const cookie = res.headers['set-cookie'];
  assert.match(cookie, /HttpOnly/);
  assert.match(cookie, /Secure/);
  assert.match(cookie, /SameSite=Strict/);
  assert.match(cookie, /Max-Age=14400/);
  assert.equal(typeof res.corps.data.consoleKey, 'string');
  assert.equal(res.corps.data.consoleKey.length, 48);
});

test('POST /api/console-login refuse un mot de passe erroné sans révéler la cause', async () => {
  const res = reponse();
  await login(requete({ body: { password: 'incorrect' }, headers: { 'x-forwarded-for': '198.51.100.2' } }), res);
  assert.equal(res.statusCode, 401);
  assert.equal(res.corps.code, 'INVALID_CREDENTIALS');
});

test('POST /api/console-login bloque après cinq échecs', async () => {
  const ip = '198.51.100.3';
  for (let i = 0; i < 5; i++) {
    const res = reponse();
    await login(requete({ body: { password: 'faux-' + i }, headers: { 'x-forwarded-for': ip } }), res);
    assert.equal(res.statusCode, 401);
  }
  const res = reponse();
  await login(requete({ body: { password: MOT_DE_PASSE }, headers: { 'x-forwarded-for': ip } }), res);
  assert.equal(res.statusCode, 429);
  assert.ok(Number(res.headers['retry-after']) > 0);
});

/* ── Session ──────────────────────────────────────────────────────────── */

test('GET /api/console-session : non authentifié sans cookie', async () => {
  const res = reponse();
  await session(requete({ method: 'GET' }), res);
  assert.equal(res.statusCode, 200);
  assert.equal(res.corps.data.authenticated, false);
  assert.equal(res.corps.data.configured, true);
  assert.equal(res.corps.data.backendConfigured, false);
});

test('GET /api/console-session : authentifié avec le cookie émis par /api/login', async () => {
  const resLogin = reponse();
  await login(requete({ body: { password: MOT_DE_PASSE }, headers: { 'x-forwarded-for': '198.51.100.4' } }), resLogin);
  const cookie = cookieDe(resLogin);

  const res = reponse();
  await session(requete({ method: 'GET', headers: { cookie } }), res);
  assert.equal(res.corps.data.authenticated, true);
  assert.ok(res.corps.data.expiresAt);
});

test('POST /api/console-logout efface le cookie', async () => {
  const res = reponse();
  await logout(requete({}), res);
  assert.equal(res.statusCode, 200);
  assert.match(res.headers['set-cookie'], /Max-Age=0/);
});

/* ── Relais vers le backend ───────────────────────────────────────────── */

async function sessionValide() {
  const res = reponse();
  await login(requete({ body: { password: MOT_DE_PASSE }, headers: { 'x-forwarded-for': '198.51.100.9' } }), res);
  return { cookie: cookieDe(res), cle: cleDe(res) };
}

async function cookieValide() {
  return (await sessionValide()).cookie;
}

test('POST /api/console-proxy refuse sans session', async () => {
  const res = reponse();
  await proxy(requete({ body: { method: 'GET', path: '/api/admin/users' } }), res);
  assert.equal(res.statusCode, 401);
});

test('POST /api/console-proxy exige l’en-tête anti-CSRF', async () => {
  const { cookie, cle } = await sessionValide();
  const res = reponse();
  await proxy(
    requete({
      body: { method: 'GET', path: '/api/admin/users' },
      // Clé de console valide, mais aucun en-tête X-Admin-Request.
      headers: { cookie, 'x-console-key': cle },
    }),
    res,
  );
  assert.equal(res.statusCode, 403);
  assert.equal(res.corps.code, 'CSRF_HEADER_MISSING');
});

test('POST /api/console-proxy refuse une requête sans clé de console', async () => {
  const { cookie } = await sessionValide();
  const res = reponse();
  await proxy(
    requete({
      body: { method: 'GET', path: '/api/admin/maintenance' },
      headers: { cookie, 'x-admin-request': '1' },
    }),
    res,
  );
  assert.equal(res.statusCode, 401);
  assert.equal(res.corps.code, 'CONSOLE_KEY_REQUIRED');
});

test('POST /api/console-proxy refuse une clé de console erronée', async () => {
  const { cookie } = await sessionValide();
  const res = reponse();
  await proxy(
    requete({
      body: { method: 'GET', path: '/api/admin/maintenance' },
      headers: { cookie, 'x-admin-request': '1', 'x-console-key': 'a'.repeat(48) },
    }),
    res,
  );
  assert.equal(res.statusCode, 401);
  assert.equal(res.corps.code, 'CONSOLE_KEY_REQUIRED');
});

test('POST /api/console-proxy refuse un chemin hors administration', async () => {
  const { cookie, cle } = await sessionValide();
  const res = reponse();
  await proxy(
    requete({
      body: { method: 'GET', path: '/api/me' },
      headers: { cookie, 'x-admin-request': '1', 'x-console-key': cle },
    }),
    res,
  );
  assert.equal(res.statusCode, 422);
});

test('POST /api/console-proxy refuse une méthode non autorisée', async () => {
  const { cookie, cle } = await sessionValide();
  const res = reponse();
  await proxy(
    requete({
      body: { method: 'TRACE', path: '/api/admin/users/1' },
      headers: { cookie, 'x-admin-request': '1', 'x-console-key': cle },
    }),
    res,
  );
  assert.equal(res.statusCode, 422);
});

test('POST /api/console-proxy signale un backend non configuré (503 explicite)', async () => {
  const { cookie, cle } = await sessionValide();
  delete process.env.BACKEND_BASE_URL;
  delete process.env.BACKEND_ADMIN_TOKEN;
  const res = reponse();
  await proxy(
    requete({
      body: { method: 'GET', path: '/api/admin/maintenance' },
      headers: { cookie, 'x-admin-request': '1', 'x-console-key': cle },
    }),
    res,
  );
  assert.equal(res.statusCode, 503);
  assert.equal(res.corps.code, 'BACKEND_NOT_CONFIGURED');
});

/* ── Configuration Vercel ─────────────────────────────────────────────── */

const fs = require('node:fs');
const path = require('node:path');

test('le repli SPA de Vercel n’avale ni /api ni la console', () => {
  const config = JSON.parse(
    fs.readFileSync(path.join(__dirname, '..', '..', 'vercel.json'), 'utf8'),
  );
  const repli = config.rewrites[config.rewrites.length - 1].source;
  // Le repli contient une anticipation négative sur `api/` et `admin/`.
  assert.ok(repli.includes('api/'), 'le repli ne protège pas /api/');
  assert.ok(repli.includes('admin/'), 'le repli ne protège pas /admin/');
  assert.ok(repli.startsWith('/((?!'), 'le repli doit exclure explicitement ces préfixes');

  // La console est bien servie sur sa propre route, avant le repli.
  const sources = config.rewrites.map((r) => r.source);
  assert.ok(sources.indexOf('/admin') >= 0);
  assert.ok(sources.indexOf('/admin') < sources.length - 1);
});

test('la console a une CSP stricte, distincte de celle du site public', () => {
  const config = JSON.parse(
    fs.readFileSync(path.join(__dirname, '..', '..', 'vercel.json'), 'utf8'),
  );
  const bloc = config.headers.find((h) => h.source === '/admin/(.*)');
  assert.ok(bloc, 'bloc d’en-têtes /admin/(.*) absent');
  const csp = bloc.headers.find((h) => h.key === 'Content-Security-Policy').value;
  assert.match(csp, /default-src 'none'/);
  assert.match(csp, /frame-ancestors 'none'/);
  // Aucune script inline autorisé sur la console.
  assert.ok(!csp.includes("script-src 'self' 'unsafe-inline'"));
  const robots = bloc.headers.find((h) => h.key === 'X-Robots-Tag').value;
  assert.match(robots, /noindex/);
});

/* ── Contrat réel du backend ──────────────────────────────────────────── */

test('le relais appelle le backend avec l’en-tête x-admin-key attendu', async () => {
  process.env.BACKEND_BASE_URL = 'https://backend.exemple.test';
  process.env.BACKEND_ADMIN_TOKEN = 'jeton-de-test';
  const appels = [];
  const fetchOriginal = global.fetch;
  global.fetch = async (url, init) => {
    appels.push({ url, init });
    return { status: 200, text: async () => '{"stats":{"totalUsers":3}}' };
  };
  try {
    const r = await L.appelerBackend('/api/admin/stats', 'GET');
    assert.equal(r.status, 200);
    assert.equal(r.body.stats.totalUsers, 3);
    assert.equal(appels[0].url, 'https://backend.exemple.test/api/admin/stats');
    assert.equal(appels[0].init.headers['x-admin-key'], 'jeton-de-test');
    assert.equal(appels[0].init.body, undefined);
  } finally {
    global.fetch = fetchOriginal;
    delete process.env.BACKEND_BASE_URL;
    delete process.env.BACKEND_ADMIN_TOKEN;
  }
});

test('le relais transmet le corps JSON des actions', async () => {
  process.env.BACKEND_BASE_URL = 'https://backend.exemple.test';
  process.env.BACKEND_ADMIN_TOKEN = 'jeton-de-test';
  let corpsRecu = null;
  const fetchOriginal = global.fetch;
  global.fetch = async (_url, init) => {
    corpsRecu = init.body;
    return { status: 200, text: async () => '{"success":true}' };
  };
  try {
    await L.appelerBackend('/api/admin/user/u1/activate', 'POST', { reason: 'support' });
    assert.equal(corpsRecu, JSON.stringify({ reason: 'support' }));
  } finally {
    global.fetch = fetchOriginal;
    delete process.env.BACKEND_BASE_URL;
    delete process.env.BACKEND_ADMIN_TOKEN;
  }
});

test('une réponse non JSON du backend ne fait pas planter le relais', async () => {
  process.env.BACKEND_BASE_URL = 'https://backend.exemple.test';
  process.env.BACKEND_ADMIN_TOKEN = 'jeton-de-test';
  const fetchOriginal = global.fetch;
  global.fetch = async () => ({ status: 502, text: async () => '<html>Bad gateway</html>' });
  try {
    const r = await L.appelerBackend('/api/admin/stats', 'GET');
    assert.equal(r.status, 502);
    assert.equal(r.body.code, 'BAD_GATEWAY');
  } finally {
    global.fetch = fetchOriginal;
    delete process.env.BACKEND_BASE_URL;
    delete process.env.BACKEND_ADMIN_TOKEN;
  }
});

test('le CSS de la console neutralise bien l’attribut hidden', () => {
  const css = fs.readFileSync(path.join(__dirname, '..', 'admin', 'style.css'), 'utf8');
  // Régression réelle : `display: grid` sur .ecran-connexion annulait `hidden`,
  // le formulaire restait affiché après connexion.
  assert.match(css, /\[hidden\]\s*\{\s*display:\s*none\s*!important;?\s*\}/);
  // La règle de grille de l'écran de connexion reste en place : c'est bien
  // l'override `!important` qui rétablit le comportement de `hidden`.
  assert.match(css, /\.ecran-connexion\s*\{[^}]*display:\s*grid/);
});

test('aucun style inline dans la console (la CSP les bloque)', () => {
  for (const fichier of ['index.html', 'app.js']) {
    const contenu = fs.readFileSync(path.join(__dirname, '..', 'admin', fichier), 'utf8');
    assert.ok(!/\sstyle="/.test(contenu), `${fichier} contient un attribut style inline`);
  }
  const css = fs.readFileSync(path.join(__dirname, '..', 'admin', 'style.css'), 'utf8');
  assert.match(css, /\.espace-haut\s*\{/);
});

test('la page lit le même nom de champ que la fonction de session', () => {
  const session = fs.readFileSync(path.join(__dirname, '..', '..', 'api', 'console-session.js'), 'utf8');
  const page = fs.readFileSync(path.join(__dirname, '..', 'admin', 'app.js'), 'utf8');
  // Régression réelle : le serveur renvoyait `backendConfigured`, la page lisait
  // `backendConfigure` → le badge affichait « non configuré » en permanence.
  assert.match(session, /backendConfigured\s*:/);
  assert.match(page, /d\.backendConfigured/);
  assert.ok(!/d\.backendConfigure\b(?!d)/.test(page), 'lecture d’un champ inexistant');
});

test('le mot de passe est nettoyé des espaces et caractères invisibles', () => {
  const page = fs.readFileSync(path.join(__dirname, '..', 'admin', 'app.js'), 'utf8');
  assert.match(page, /function nettoyerMotDePasse/);
  assert.match(page, /const motDePasse = nettoyerMotDePasse\(/);
  // Reproduit le nettoyage pour vérifier le comportement attendu.
  const nettoyer = (v) => String(v || '').replace(/[\s\u00A0\u2000-\u200D\uFEFF]/g, '');
  assert.equal(nettoyer(' OmniSMS-Admin-2026 '), 'OmniSMS-Admin-2026');
  assert.equal(nettoyer('OmniSMS-Admin-2026\u00A0'), 'OmniSMS-Admin-2026');
  assert.equal(nettoyer('OmniSMS-Admin-2026\u200B'), 'OmniSMS-Admin-2026');
});

test('les actifs de la console sont versionnés et la version est affichée', () => {
  const html = fs.readFileSync(path.join(__dirname, '..', 'admin', 'index.html'), 'utf8');
  assert.match(html, /app\.js\?v=/);
  assert.match(html, /style\.css\?v=/);
  const page = fs.readFileSync(path.join(__dirname, '..', 'admin', 'app.js'), 'utf8');
  assert.match(page, /VERSION_CONSOLE = '/);
});

test('le relais accepte PUT pour la maintenance', () => {
  const proxy = fs.readFileSync(path.join(__dirname, '..', '..', 'api', 'console-proxy.js'), 'utf8');
  const liste = proxy.match(/const METHODES = \[([^\]]+)\]/);
  assert.ok(liste, 'liste des méthodes introuvable');
  assert.ok(/'PUT'/.test(liste[1]), 'PUT doit être autorisé');
  assert.ok(/'POST'/.test(liste[1]), 'POST doit être autorisé');
});

test('la fonction tableau accepte des lignes HTML comme des listes de cellules', () => {
  const page = fs.readFileSync(path.join(__dirname, '..', 'admin', 'app.js'), 'utf8');
  const debut = page.indexOf('function tableau(');
  assert.ok(debut > 0);
  const fin = page.indexOf('\n}', debut) + 2;
  const source = page.slice(debut, fin);
  const echapper = (v) => String(v);
  const tableau = new Function('echapper', `${source}; return tableau;`)(echapper);
  // Ligne sous forme de texte : c'était la régression (`l.join is not a function`).
  assert.match(tableau(['A'], ['<td>1</td>']), /<tbody><tr><td>1<\/td><\/tr>/);
  // Ligne sous forme de cellules.
  assert.match(tableau(['A'], [['<td>2</td>']]), /<tbody><tr><td>2<\/td><\/tr>/);
  // Liste vide.
  assert.match(tableau(['A'], []), /Aucun élément/);
});

test('la console offre un bouton de fin de maintenance', () => {
  const html = fs.readFileSync(path.join(__dirname, '..', 'admin', 'index.html'), 'utf8');
  assert.match(html, /id="bouton-terminer-maintenance"/);
  assert.match(html, /id="etat-maintenance"/);
  const page = fs.readFileSync(path.join(__dirname, '..', 'admin', 'app.js'), 'utf8');
  assert.match(page, /function majEtatMaintenance/);
  // Le bouton doit écrire enabled:false sur la route de maintenance.
  const bloc = page.slice(page.indexOf("$('#bouton-terminer-maintenance')"));
  assert.match(bloc, /enabled: false/);
  assert.match(bloc, /'\/api\/admin\/maintenance', 'PUT'/);
});
