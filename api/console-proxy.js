'use strict';

/**
 * POST /api/console-proxy — unique porte d'entrée vers l'API d'administration du backend.
 *
 * Le navigateur n'envoie que `{ method, path, body }` ; le jeton du backend
 * (`BACKEND_ADMIN_TOKEN`) est ajouté ici, côté serveur, et n'est jamais exposé.
 *
 * Défenses :
 *  - session administrateur obligatoire (cookie HttpOnly signé) ;
 *  - même origine exigée ;
 *  - en-tête personnalisé `X-Admin-Request: 1` exigé (un formulaire HTML étranger
 *    ne peut pas l'ajouter, ce qui bloque le CSRF même si le cookie fuitait) ;
 *  - clé de console exigée (`X-Console-Key`) : valeur aléatoire remise à la page
 *    au moment de la connexion et conservée dans son `sessionStorage`. Un script
 *    injecté dans une autre page du même domaine ne peut pas la lire, donc le
 *    cookie de session, seul, ne permet aucune action ;
 *  - liste blanche stricte des chemins : aucune requête arbitraire, donc pas de
 *    SSRF vers un autre hôte ni vers les routes utilisateur ;
 *  - méthodes limitées à GET, POST, PATCH, DELETE.
 */

const L = require('./_lib.js');

// PUT est indispensable : la maintenance s'écrit avec PUT
// `/api/admin/maintenance`. Sans lui, le relais répondait
// « Méthode non autorisée » alors que le backend acceptait la route.
const METHODES = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'];

module.exports = async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return L.refus(res, 405, 'METHOD_NOT_ALLOWED');
  }
  const session = L.sessionCourante(req);
  if (!session) return L.refus(res, 401, 'UNAUTHORIZED');
  const cleEnvoyee = String(req.headers['x-console-key'] || '');
  if (!L.cleConsoleValide(cleEnvoyee, session.ck)) {
    return L.refus(res, 401, 'CONSOLE_KEY_REQUIRED');
  }
  if (!L.origineAutorisee(req)) return L.refus(res, 403, 'ORIGIN_REFUSED');
  if (req.headers['x-admin-request'] !== '1') return L.refus(res, 403, 'CSRF_HEADER_MISSING');

  const corps = await L.lireCorps(req);
  const methode = String(corps.method || 'GET').toUpperCase();
  const chemin = String(corps.path || '');

  if (!METHODES.includes(methode)) return L.refus(res, 422, 'VALIDATION', 'Méthode non autorisée.');
  if (!L.cheminAdminValide(chemin)) {
    return L.refus(res, 422, 'VALIDATION', "Chemin hors de l'API d'administration.");
  }

  const resultat = await L.appelerBackend(chemin, methode, corps.body);
  return L.json(res, resultat.status, resultat.body);
};
