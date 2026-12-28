'use strict';

/** POST /api/console-logout — détruit le cookie de session. */

const L = require('./_lib.js');

module.exports = async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return L.refus(res, 405, 'METHOD_NOT_ALLOWED');
  }
  L.json(res, 200, { success: true, data: { authenticated: false } }, { 'Set-Cookie': L.cookieExpire() });
};
