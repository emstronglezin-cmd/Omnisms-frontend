'use strict';

/**
 * Outils partagés des fonctions serverless de la page d'administration OmniSMS.
 *
 * Règles de conception :
 *  - aucun secret n'est jamais envoyé au navigateur ;
 *  - l'agent backend n'est joignable qu'avec un jeton gardé côté serveur
 *    (`BACKEND_ADMIN_TOKEN`), ajouté par la fonction `proxy` ;
 *  - l'administrateur s'authentifie par mot de passe, vérifié contre un hachage
 *    scrypt contenu dans la variable d'environnement `ADMIN_PASSWORD_HASH` ;
 *  - la session est un cookie HttpOnly signé (HMAC-SHA256), jamais un jeton
 *    stocké dans `localStorage`.
 */

const crypto = require('node:crypto');

const COOKIE_NAME = 'omnisms_admin_session';
const SESSION_TTL_SECONDS = 60 * 60 * 4; // 4 heures
const MAX_FAILED_ATTEMPTS = 5;
const WINDOW_MS = 15 * 60 * 1000;

/* ── Réponses ─────────────────────────────────────────────────────────── */

function json(res, status, payload, extraHeaders) {
  const body = JSON.stringify(payload);
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'no-referrer');
  if (extraHeaders) {
    for (const [k, v] of Object.entries(extraHeaders)) res.setHeader(k, v);
  }
  res.end(body);
}

function refus(res, status, code, message) {
  json(res, status, { success: false, code, message: message || code });
}

/* ── Corps de requête ─────────────────────────────────────────────────── */

async function lireCorps(req, limiteOctets = 64 * 1024) {
  if (req.body && typeof req.body === 'object') return req.body;
  if (typeof req.body === 'string') {
    try {
      return JSON.parse(req.body);
    } catch {
      return {};
    }
  }
  return await new Promise((resolve) => {
    let total = 0;
    const morceaux = [];
    req.on('data', (c) => {
      total += c.length;
      if (total > limiteOctets) {
        resolve({});
        req.destroy();
        return;
      }
      morceaux.push(c);
    });
    req.on('end', () => {
      if (!morceaux.length) return resolve({});
      try {
        resolve(JSON.parse(Buffer.concat(morceaux).toString('utf8')));
      } catch {
        resolve({});
      }
    });
    req.on('error', () => resolve({}));
  });
}

/* ── Mot de passe ─────────────────────────────────────────────────────── */

/**
 * Vérifie un mot de passe contre un hachage au format
 * `scrypt$<sel base64>$<empreinte base64>`, produit par `tool/admin_password.js`.
 * La comparaison est faite en temps constant.
 */
function verifierMotDePasse(motDePasse, hache) {
  if (typeof motDePasse !== 'string' || typeof hache !== 'string') return false;
  const parties = hache.split('$');
  if (parties.length !== 3 || parties[0] !== 'scrypt') return false;
  const sel = Buffer.from(parties[1], 'base64');
  const attendu = Buffer.from(parties[2], 'base64');
  if (!sel.length || !attendu.length) return false;
  const calcule = crypto.scryptSync(motDePasse.normalize('NFKC'), sel, attendu.length, {
    N: 16384,
    r: 8,
    p: 1,
  });
  return calcule.length === attendu.length && crypto.timingSafeEqual(calcule, attendu);
}

/* ── Session signée ───────────────────────────────────────────────────── */

function secret() {
  const s = process.env.ADMIN_SESSION_SECRET;
  return s && s.length >= 32 ? s : null;
}

function signer(charge) {
  const s = secret();
  if (!s) return null;
  const corps = Buffer.from(JSON.stringify(charge)).toString('base64url');
  const mac = crypto.createHmac('sha256', s).update(corps).digest('base64url');
  return `${corps}.${mac}`;
}

function verifierJeton(jeton) {
  const s = secret();
  if (!s || typeof jeton !== 'string') return null;
  const [corps, mac] = jeton.split('.');
  if (!corps || !mac) return null;
  const attendu = crypto.createHmac('sha256', s).update(corps).digest('base64url');
  const a = Buffer.from(mac);
  const b = Buffer.from(attendu);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return null;
  let charge;
  try {
    charge = JSON.parse(Buffer.from(corps, 'base64url').toString('utf8'));
  } catch {
    return null;
  }
  if (!charge || charge.sub !== 'admin') return null;
  if (typeof charge.exp !== 'number' || charge.exp * 1000 < Date.now()) return null;
  return charge;
}

/**
 * Compare la clé de console envoyée à celle scellée dans le cookie de session.
 * Comparaison en temps constant ; toute longueur différente est refusée avant.
 */
function cleConsoleValide(envoyee, attendue) {
  if (typeof envoyee !== 'string' || typeof attendue !== 'string') return false;
  if (!envoyee.length || envoyee.length !== attendue.length) return false;
  const a = Buffer.from(envoyee);
  const b = Buffer.from(attendue);
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

function lireCookies(req) {
  const brut = req.headers.cookie || '';
  const out = {};
  for (const partie of brut.split(';')) {
    const i = partie.indexOf('=');
    if (i > 0) out[partie.slice(0, i).trim()] = decodeURIComponent(partie.slice(i + 1).trim());
  }
  return out;
}

function sessionCourante(req) {
  return verifierJeton(lireCookies(req)[COOKIE_NAME]);
}

function cookieSession(jeton, maxAge) {
  const morceaux = [
    `${COOKIE_NAME}=${encodeURIComponent(jeton)}`,
    'Path=/',
    'HttpOnly',
    'Secure',
    'SameSite=Strict',
    `Max-Age=${maxAge}`,
  ];
  return morceaux.join('; ');
}

/* ── Limitation des tentatives de connexion ───────────────────────────── */

const tentatives = new Map();

function ipDe(req) {
  const xf = req.headers['x-forwarded-for'];
  if (typeof xf === 'string' && xf.length) return xf.split(',')[0].trim();
  return req.socket?.remoteAddress || 'inconnue';
}

function etatLimite(ip) {
  const e = tentatives.get(ip);
  if (!e) return { bloque: false };
  if (e.bloqueJusqua && e.bloqueJusqua > Date.now()) {
    return { bloque: true, secondes: Math.ceil((e.bloqueJusqua - Date.now()) / 1000) };
  }
  if (Date.now() - e.debut > WINDOW_MS) {
    tentatives.delete(ip);
    return { bloque: false };
  }
  return { bloque: false, restants: MAX_FAILED_ATTEMPTS - e.echecs };
}

function enregistrerEchec(ip) {
  const maintenant = Date.now();
  const e = tentatives.get(ip);
  if (!e || maintenant - e.debut > WINDOW_MS) {
    tentatives.set(ip, { debut: maintenant, echecs: 1, bloqueJusqua: 0 });
    return { restants: MAX_FAILED_ATTEMPTS - 1 };
  }
  e.echecs += 1;
  if (e.echecs >= MAX_FAILED_ATTEMPTS) {
    e.bloqueJusqua = maintenant + WINDOW_MS;
  }
  return { restants: Math.max(0, MAX_FAILED_ATTEMPTS - e.echecs) };
}

function reinitialiserLimite(ip) {
  tentatives.delete(ip);
}

/* ── Contrôles de requête ─────────────────────────────────────────────── */

/**
 * Refuse une requête dont l'origine ne correspond pas à l'hôte servi.
 * Deuxième barrière anti-CSRF, en plus du cookie `SameSite=Strict` et de
 * l'en-tête `X-Admin-Request` exigé par la fonction `proxy`.
 */
function origineAutorisee(req) {
  const origine = req.headers.origin;
  if (!origine) return true; // requête du même site sans en-tête Origin
  try {
    const o = new URL(origine);
    const hote = req.headers.host;
    return !!hote && o.host === hote;
  } catch {
    return false;
  }
}

function methodeAutorisee(req, methodes) {
  return methodes.includes(req.method);
}

/* ── Appel du backend ─────────────────────────────────────────────────── */

// Routes RÉELLES montées par le backend (`routes/admin.js`, `routes/credits.admin.js`)
// plus celles attendues pour la maintenance et les annonces (à créer côté serveur).
// Tout le reste est refusé : aucune requête arbitraire ne peut traverser le relais.
const CHEMIN_ADMIN = /^\/api\/admin\/(health|stats|users|user|payments|subscriptions|credits|maintenance|announcements|audit|overview)(\/[A-Za-z0-9._-]{1,64}){0,3}(\?[A-Za-z0-9._~%=,&-]{0,400})?$/;

function cheminAdminValide(chemin) {
  return typeof chemin === 'string' && CHEMIN_ADMIN.test(chemin);
}

async function appelerBackend(chemin, methode, corps) {
  const base = (process.env.BACKEND_BASE_URL || '').replace(/\/+$/, '');
  const jeton = process.env.BACKEND_ADMIN_TOKEN || '';
  if (!base || !jeton) {
    return {
      status: 503,
      body: {
        success: false,
        code: 'BACKEND_NOT_CONFIGURED',
        message:
          "L'API d'administration du backend n'est pas encore configurée. Voir docs/PROMPT_BACKEND_ADMIN_MAINTENANCE.md.",
      },
    };
  }
  const controleur = new AbortController();
  const minuteur = setTimeout(() => controleur.abort(), 20000);
  try {
    const reponse = await fetch(base + chemin, {
      method: methode,
      headers: {
        // Contrat réel du backend : `x-admin-key` == ADMIN_KEY (comparaison en
        // temps constant côté serveur). `Authorization` est ajouté en plus pour
        // rester compatible avec une future API à jeton.
        'x-admin-key': jeton,
        Authorization: `Bearer ${jeton}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
        'User-Agent': 'OmniSMS-Admin/1.0',
      },
      body: corps && methode !== 'GET' && methode !== 'HEAD' ? JSON.stringify(corps) : undefined,
      signal: controleur.signal,
    });
    const texte = await reponse.text();
    let donnees;
    try {
      donnees = texte ? JSON.parse(texte) : {};
    } catch {
      donnees = { success: false, code: 'BAD_GATEWAY', message: 'Réponse non JSON du backend.' };
    }
    return { status: reponse.status, body: donnees };
  } catch (e) {
    return {
      status: 502,
      body: {
        success: false,
        code: 'BACKEND_UNREACHABLE',
        message:
          e && e.name === 'AbortError'
            ? 'Le backend n’a pas répondu dans les 20 secondes.'
            : 'Backend injoignable.',
      },
    };
  } finally {
    clearTimeout(minuteur);
  }
}

module.exports = {
  COOKIE_NAME,
  SESSION_TTL_SECONDS,
  json,
  refus,
  lireCorps,
  verifierMotDePasse,
  signer,
  verifierJeton,
  sessionCourante,
  cleConsoleValide,
  cookieSession,
  cookieExpire: () => `${COOKIE_NAME}=; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=0`,
  ipDe,
  etatLimite,
  enregistrerEchec,
  reinitialiserLimite,
  origineAutorisee,
  methodeAutorisee,
  cheminAdminValide,
  appelerBackend,
};
