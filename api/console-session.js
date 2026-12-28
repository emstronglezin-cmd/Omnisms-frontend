'use strict';

/**
 * GET /api/console-session — état de la session courante.
 *
 * Sert au chargement de la page pour savoir s'il faut afficher le formulaire de
 * connexion ou le tableau de bord. Ne renvoie aucune donnée sensible.
 */

const L = require('./_lib.js');

module.exports = async function handler(req, res) {
  if (req.method !== 'GET') {
    res.setHeader('Allow', 'GET');
    return L.refus(res, 405, 'METHOD_NOT_ALLOWED');
  }
  const configure =
    !!process.env.ADMIN_PASSWORD_HASH && !!process.env.ADMIN_SESSION_SECRET;
  const session = L.sessionCourante(req);
  return L.json(res, 200, {
    success: true,
    data: {
      configured: configure,
      backendConfigured: !!(process.env.BACKEND_BASE_URL && process.env.BACKEND_ADMIN_TOKEN),
      authenticated: !!session,
      expiresAt: session ? new Date(session.exp * 1000).toISOString() : null,
    },
  });
};
