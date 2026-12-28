'use strict';

/**
 * POST /api/console-login — authentification de l'administrateur.
 *
 * Sécurité :
 *  - mot de passe comparé à un hachage scrypt (variable `ADMIN_PASSWORD_HASH`),
 *    en temps constant ;
 *  - 5 tentatives par quart d'heure et par IP, puis blocage d'un quart d'heure ;
 *  - cookie de session HttpOnly + Secure + SameSite=Strict, signé HMAC ;
 *  - aucune indication sur la cause exacte d'un échec (pas d'énumération).
 */

const L = require('./_lib.js');

module.exports = async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return L.refus(res, 405, 'METHOD_NOT_ALLOWED');
  }
  if (!L.origineAutorisee(req)) return L.refus(res, 403, 'ORIGIN_REFUSED');

  if (!process.env.ADMIN_PASSWORD_HASH || !process.env.ADMIN_SESSION_SECRET) {
    return L.refus(
      res,
      503,
      'ADMIN_NOT_CONFIGURED',
      "Les variables ADMIN_PASSWORD_HASH et ADMIN_SESSION_SECRET doivent être définies dans Vercel.",
    );
  }

  const ip = L.ipDe(req);
  const limite = L.etatLimite(ip);
  if (limite.bloque) {
    return L.json(
      res,
      429,
      { success: false, code: 'TOO_MANY_ATTEMPTS', message: 'Trop de tentatives. Réessayez plus tard.' },
      { 'Retry-After': String(limite.secondes) },
    );
  }

  const corps = await L.lireCorps(req);
  const motDePasse = typeof corps.password === 'string' ? corps.password : '';
  if (!motDePasse || motDePasse.length > 512) {
    return L.refus(res, 422, 'VALIDATION', 'Mot de passe manquant.');
  }

  if (!L.verifierMotDePasse(motDePasse, process.env.ADMIN_PASSWORD_HASH)) {
    const e = L.enregistrerEchec(ip);
    return L.refus(
      res,
      401,
      'INVALID_CREDENTIALS',
      e.restants > 0
        ? `Identifiants invalides. ${e.restants} tentative(s) restante(s).`
        : 'Identifiants invalides. Compte temporairement bloqué.',
    );
  }

  L.reinitialiserLimite(ip);

  // Clé de console : valeur aléatoire remise UNE fois à la page, conservée
  // dans son `sessionStorage` (jamais dans un cookie). Le relais l'exige à
  // chaque appel : un script injecté dans une autre page du même domaine ne
  // peut pas la connaître, donc le cookie seul ne suffit pas à agir.
  const cleConsole = require('node:crypto').randomBytes(24).toString('hex');

  const jeton = L.signer({
    sub: 'admin',
    iat: Math.floor(Date.now() / 1000),
    exp: Math.floor(Date.now() / 1000) + L.SESSION_TTL_SECONDS,
    jti: require('node:crypto').randomBytes(12).toString('hex'),
    ck: cleConsole,
  });
  if (!jeton) return L.refus(res, 503, 'ADMIN_NOT_CONFIGURED');

  L.json(
    res,
    200,
    {
      success: true,
      data: {
        authenticated: true,
        expiresIn: L.SESSION_TTL_SECONDS,
        consoleKey: cleConsole,
      },
    },
    { 'Set-Cookie': L.cookieSession(jeton, L.SESSION_TTL_SECONDS) },
  );
};
