// OmniSMS PWA v5.0.0 : Interface premium V5 (design uniquement, logique v4.3.0 inchangée)
// Architecture Conversations-First (WhatsApp)
// v5.0.0 : refonte visuelle dark/futuriste : zéro changement logique/API/Socket.IO

const API_BASE = 'https://omnisms-backend.onrender.com';

// ─── ICÔNES SVG (Material Icons, Apache-2.0) ────────────────────────────────
// Même famille d'icônes que l'application mobile Flutter (Icons.*), pour une
// identité cohérente entre la PWA et l'app. Les tracés sont inline : aucune
// requête réseau, aucune dépendance ajoutée. La couleur hérite du texte
// (currentColor) et la taille suit le font-size du conteneur (1em), donc le
// design existant n'est pas modifié.
const OMNI_ICONS = {
  warning: "M1 21h22L12 2 1 21zm12-3h-2v-2h2v2zm0-4h-2v-4h2v4z",
  chat: "M20 2H4c-1.1 0-1.99.9-1.99 2L2 22l4-4h14c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2zM6 9h12v2H6V9zm8 5H6v-2h8v2zm4-6H6V6h12v2z",
  person: "M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4zm0 2c-2.67 0-8 1.34-8 4v2h16v-2c0-2.66-5.33-4-8-4z",
  group: "M16 11c1.66 0 2.99-1.34 2.99-3S17.66 5 16 5c-1.66 0-3 1.34-3 3s1.34 3 3 3zm-8 0c1.66 0 2.99-1.34 2.99-3S9.66 5 8 5C6.34 5 5 6.34 5 8s1.34 3 3 3zm0 2c-2.33 0-7 1.17-7 3.5V19h14v-2.5c0-2.33-4.67-3.5-7-3.5zm8 0c-.29 0-.62.02-.97.05 1.16.84 1.97 1.97 1.97 3.45V19h6v-2.5c0-2.33-4.67-3.5-7-3.5z",
  check_circle: "M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-2 15-5-5 1.41-1.41L10 14.17l7.59-7.59L19 8l-9 9z",
  construction: "M17.5,10c1.93,0,3.5-1.57,3.5-3.5c0-0.58-0.16-1.12-0.41-1.6l-2.7,2.7L16.4,6.11l2.7-2.7C18.62,3.16,18.08,3,17.5,3 C15.57,3,14,4.57,14,6.5c0,0.41,0.08,0.8,0.21,1.16l-1.85,1.85l-1.78-1.78l0.71-0.71L9.88,5.61L12,3.49 c-1.17-1.17-3.07-1.17-4.24,0L4.22,7.03l1.41,1.41H2.81L2.1,9.15l3.54,3.54l0.71-0.71V9.15l1.41,1.41l0.71-0.71l1.78,1.78 l-7.41,7.41l2.12,2.12L16.34,9.79C16.7,9.92,17.09,10,17.5,10z",
  workspace_premium: "M9.68,13.69L12,11.93l2.31,1.76l-0.88-2.85L15.75,9h-2.84L12,6.19L11.09,9H8.25l2.31,1.84L9.68,13.69z M20,10 c0-4.42-3.58-8-8-8s-8,3.58-8,8c0,2.03,0.76,3.87,2,5.28V23l6-2l6,2v-7.72C19.24,13.87,20,12.03,20,10z M12,4c3.31,0,6,2.69,6,6 s-2.69,6-6,6s-6-2.69-6-6S8.69,4,12,4z",
  install_mobile: "M17,18H7V6h7V1H7C5.9,1,5,1.9,5,3v18c0,1.1,0.9,2,2,2h10c1.1,0,2-0.9,2-2v-5h-2V18z",
  cloud_download: "M19.35 10.04C18.67 6.59 15.64 4 12 4 9.11 4 6.6 5.64 5.35 8.04 2.34 8.36 0 10.91 0 14c0 3.31 2.69 6 6 6h13c2.76 0 5-2.24 5-5 0-2.64-2.05-4.78-4.65-4.96zM17 13l-5 5-5-5h3V9h4v4h3z",
  phone_android: "M16 1H8C6.34 1 5 2.34 5 4v16c0 1.66 1.34 3 3 3h8c1.66 0 3-1.34 3-3V4c0-1.66-1.34-3-3-3zm-2 20h-4v-1h4v1zm3.25-3H6.75V4h10.5v14z",
  description: "M14 2H6c-1.1 0-1.99.9-1.99 2L4 20c0 1.1.89 2 1.99 2H18c1.1 0 2-.9 2-2V8l-6-6zm2 16H8v-2h8v2zm0-4H8v-2h8v2zm-3-5V3.5L18.5 9H13z",
  play_arrow: "M8 5v14l11-7z",
  pause: "M6 19h4V5H6v14zm8-14v14h4V5h-4z",
  stop: "M6 6h12v12H6z",
  mic: "M12 14c1.66 0 2.99-1.34 2.99-3L15 5c0-1.66-1.34-3-3-3S9 3.34 9 5v6c0 1.66 1.34 3 3 3zm5.3-3c0 3-2.54 5.1-5.3 5.1S6.7 14 6.7 11H5c0 3.41 2.72 6.23 6 6.72V21h2v-3.28c3.28-.48 6-3.3 6-6.72h-1.7z",
  delete: "M6 19c0 1.1.9 2 2 2h8c1.1 0 2-.9 2-2V7H6v12zM19 4h-3.5l-1-1h-5l-1 1H5v2h14V4z",
  done: "M9 16.2L4.8 12l-1.4 1.4L9 19 21 7l-1.4-1.4L9 16.2z",
  done_all: "M18 7l-1.41-1.41-6.34 6.34 1.41 1.41L18 7zm4.24-1.41L11.66 16.17 7.48 12l-1.41 1.41L11.66 19l12-12-1.42-1.41zM.41 13.41L6 19l1.41-1.41L1.83 12 .41 13.41z",
  lock: "M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zm-6 9c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1 1.71 0 3.1 1.39 3.1 3.1v2z",
  logout: "M17 7l-1.41 1.41L18.17 11H8v2h10.17l-2.58 2.58L17 17l5-5zM4 5h8V3H4c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h8v-2H4V5z",
  photo_camera: "M9 2L7.17 4H4c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h16c1.1 0 2-.9 2-2V6c0-1.1-.9-2-2-2h-3.17L15 2H9zm3 15c-2.76 0-5-2.24-5-5s2.24-5 5-5 5 2.24 5 5-2.24 5-5 5z",
  edit: "M3 17.25V21h3.75L17.81 9.94l-3.75-3.75L3 17.25zM20.71 7.04c.39-.39.39-1.02 0-1.41l-2.34-2.34c-.39-.39-1.02-.39-1.41 0l-1.83 1.83 3.75 3.75 1.83-1.83z"
};

/** Retourne le markup SVG d'une icône (chaîne vide si le nom est inconnu). */
function omniIcon(name) {
  const d = OMNI_ICONS[name];
  if (!d) return '';
  return '<svg class="svg-icon" viewBox="0 0 24 24" aria-hidden="true"><path d="' + d + '"/></svg>';
}

// ─── STATE ────────────────────────────────────────────────────────────────────
const State = {
  token:            localStorage.getItem('auth_token'),
  user:             JSON.parse(localStorage.getItem('user_data') || 'null'),
  currentTab:       'messages',
  conversations:    [],
  activeConvId:     null,
  activeConvMsgs:   [],
  activeConvInfo:   null,
  contacts:         [],
  groups:           [],
  pollTimer:        null,
  mediaRecorder:    null,
  audioChunks:      [],
  recordingTimer:   null,
  recordingSeconds: 0,
  isRecording:      false,
  // Anti-race : empêche les requêtes bg de rappeler logout après une déconnexion volontaire
  _loggedOut:       false,
  // Flux Google (connexion + import contacts) : anti double-clic et suivi du retour
  _googleBusy:          false,
  _googleWin:           null,
  _googleWatcher:       null,
  _googleMsgHandler:    null,
  _googleStorageHandler: null,
};

// ─── API ──────────────────────────────────────────────────────────────────────
const API = {
  // Routes publiques qui n'ont JAMAIS besoin d'un token d'authentification.
  // Ces routes ne doivent PAS recevoir un ancien token invalide.
  // Les endpoints OTP sont publics : ni Bearer, ni déconnexion automatique
  // sur 401 (un code faux n'est pas une session expirée).
  _publicRoutes: [
    '/api/auth/login',
    '/api/auth/register',
    '/api/auth/send-otp',
    '/api/auth/verify-otp',
  ],

  // Contrat backend (docs/GOOGLE_AUTH_FLUTTER.md) : « Aucun Bearer sur
  // /api/auth/google ni /api/auth/google/exchange ». Correspondance EXACTE :
  // `/api/auth/google` ne doit surtout pas englober ses sous-routes :
  // `/api/auth/google/contacts/authorize` exige le Bearer OmniSMS.
  _exactPublicRoutes: ['/api/auth/google', '/api/auth/google/exchange'],

  // Ces routes peuvent renvoyer 401 sans que la session locale soit en cause
  // (code d'échange Google expiré) : ne jamais déclencher logout().
  _noLogoutOn401: ['/api/auth/google/exchange'],

  _isPublicRoute(path = '') {
    if (this._exactPublicRoutes.some(r => path === r || path.startsWith(r + '?'))) return true;
    return this._publicRoutes.some(r => path.startsWith(r));
  },

  headers(isFormData = false, path = '') {
    const h = { 'Accept': 'application/json' };
    if (!isFormData) h['Content-Type'] = 'application/json';
    // Ne jamais envoyer le token sur les routes publiques d'auth
    const isPublic = this._isPublicRoute(path);
    if (State.token && !isPublic) h['Authorization'] = `Bearer ${State.token}`;
    return h;
  },

  // Gestion centralisée des 401 :
  // - Ne jamais déclencher logout si on est déjà déconnecté (_loggedOut)
  // - Ne jamais afficher "Session expirée" sur les écrans login/register
  _handle401(path) {
    if (State._loggedOut) return;   // Déjà déconnecté : ignorer les 401 résiduels
    const isPublic = this._isPublicRoute(path);
    if (isPublic) return;           // Route publique : jamais de logout automatique
    if (this._noLogoutOn401.some(r => path.startsWith(r))) return;
    logout();
  },

  async get(path) {
    try {
      const r = await fetch(API_BASE + path, { headers: this.headers(false, path) });
      if (r.status === 401) { this._handle401(path); return null; }
      return r.ok ? r.json() : null;
    } catch { return null; }
  },
  async post(path, body, opts = {}) {
    // `opts.timeoutMs` est optionnel et n'est utilisé QUE par l'échange Google.
    // Sans cette option, le comportement est strictement identique à l'existant
    // (conversations, SMS, contacts, paiements : aucun changement).
    let ctrl  = null;
    let timer = null;
    if (opts.timeoutMs) {
      ctrl  = new AbortController();
      timer = setTimeout(() => ctrl.abort(), opts.timeoutMs);
    }
    try {
      const r = await fetch(API_BASE + path, {
        method: 'POST',
        headers: this.headers(false, path),
        body: JSON.stringify(body),
        signal: ctrl ? ctrl.signal : undefined
      });
      const data = await r.json().catch(() => ({}));
      if (r.status === 401) {
        this._handle401(path);
        // Retourner le message RÉEL du serveur, pas un message générique "Session expirée"
        // pour ne pas polluer les formulaires login/register
        return { ok: false, status: 401, data };
      }
      return { ok: r.ok, status: r.status, data };
    } catch(e) {
      // Délai dépassé : réponse explicite plutôt qu'une attente infinie.
      if (ctrl && ctrl.signal.aborted) {
        return { ok: false, status: 0, timedOut: true, data: { code: 'TIMEOUT' } };
      }
      return { ok: false, status: 0, data: { message: 'Erreur réseau : serveur en cours de démarrage...' } };
    } finally {
      if (timer) clearTimeout(timer);
    }
  },
  async postForm(path, formData) {
    try {
      const r = await fetch(API_BASE + path, {
        method: 'POST', headers: this.headers(true, path), body: formData
      });
      const data = await r.json().catch(() => ({}));
      if (r.status === 401) { this._handle401(path); return { ok: false, status: 401, data }; }
      return { ok: r.ok, status: r.status, data };
    } catch(e) { return { ok: false, status: 0, data: { message: 'Erreur réseau' } }; }
  },
  async put(path, body) {
    try {
      const r = await fetch(API_BASE + path, {
        method: 'PUT', headers: this.headers(false, path), body: JSON.stringify(body)
      });
      const data = await r.json().catch(() => ({}));
      if (r.status === 401) { this._handle401(path); return { ok: false, status: 401, data }; }
      return { ok: r.ok, status: r.status, data };
    } catch(e) { return { ok: false, status: 0, data: { message: 'Erreur réseau' } }; }
  },
  async delete(path) {
    try {
      const r = await fetch(API_BASE + path, { method: 'DELETE', headers: this.headers(false, path) });
      const data = await r.json().catch(() => ({}));
      if (r.status === 401) { this._handle401(path); return { ok: false, status: 401, data }; }
      return { ok: r.ok, status: r.status, data };
    } catch(e) { return { ok: false, data: { message: 'Erreur réseau' } }; }
  }
};

// ─── ROUTER ───────────────────────────────────────────────────────────────────
function showScreen(id) {
  document.querySelectorAll('.screen').forEach(s => s.classList.remove('active'));
  const el = document.getElementById(id);
  if (el) el.classList.add('active');
}

// ─── AUTH ─────────────────────────────────────────────────────────────────────
async function login(identifier, password) {
  setLoading('login-btn', true, 'Se connecter');
  const isPhone = /^[+\d\s\-()+]{7,20}$/.test(identifier.trim()) && !identifier.includes('@');
  const body = isPhone
    ? { phone: identifier.trim(), password }
    : { email: identifier.trim(), password };
  const res = await API.post('/api/auth/login', body);
  setLoading('login-btn', false, 'Se connecter');
  if (res.ok && res.data.token) {
    // Compte existant dont le numéro n'a jamais été vérifié : le serveur le
    // signale (`phoneVerified: false`) → reprise du parcours, sans session.
    if (otpBegin(res.data, 'login', false)) return;

    State.token = res.data.token;
    State.user  = res.data.user || { phone: identifier };
    localStorage.setItem('auth_token', State.token);
    localStorage.setItem('user_data', JSON.stringify(State.user));
    showError('login-error', '');
    // Si le compte n'a pas de téléphone (vieux compte Google/email), forcer l'ajout
    if (State.user.needsPhone || !State.user.phone) {
      initDashboard();
      // Afficher le panneau settings avec message d'avertissement
      setTimeout(() => {
        switchTab('settings');
        showToast('Merci d\'ajouter votre numéro de téléphone dans Paramètres.');
      }, 800);
    } else {
      initDashboard();
    }
  } else {
    // Afficher le message d'erreur réel du serveur (jamais "Session expirée" ici)
    const errMsg = res.data?.error || res.data?.message || '';
    // Filtrer le message "Session expirée" qui n'a aucun sens sur la page de connexion
    const displayMsg = (errMsg && !errMsg.includes('Session expir') && !errMsg.includes('TOKEN_EXPIRED'))
      ? errMsg
      : 'Identifiants incorrects. Vérifiez votre téléphone/email et mot de passe.';
    showError('login-error', displayMsg);
  }
}

async function register(name, phone, email, password) {
  setLoading('register-btn', true, "S'inscrire");
  const usernameEl = document.getElementById('reg-username');
  const username   = usernameEl?.value?.trim() || '';
  // Username est maintenant obligatoire
  if (!username) {
    setLoading('register-btn', false, "S'inscrire");
    showError('register-error', "Le nom d'utilisateur est requis.");
    return;
  }
  if (!/^[a-zA-Z0-9_.-]{2,50}$/.test(username)) {
    setLoading('register-btn', false, "S'inscrire");
    showError('register-error', "Le nom d'utilisateur ne peut contenir que des lettres, chiffres, _ . - (2-50 caractères).");
    return;
  }
  const body = { name, phone, password, username };
  if (email && email.trim()) body.email = email.trim();
  const res = await API.post('/api/auth/register', body);
  setLoading('register-btn', false, "S'inscrire");
  if (res.ok && res.data.token) {
    // Le serveur exige-t-il la vérification du numéro ? Si oui, l'écran OTP
    // prend la main et la session reste fermée.
    if (otpBegin(res.data, 'signup', true)) return;

    State.token = res.data.token;
    State.user  = res.data.user || { name, phone };
    localStorage.setItem('auth_token', State.token);
    localStorage.setItem('user_data', JSON.stringify(State.user));
    showError('register-error', '');
    initDashboard();
  } else if (res.ok) {
    // Compte créé sans token direct (ne devrait plus arriver)
    showToast('Compte créé ! Connectez-vous.');
    showScreen('screen-login');
  } else {
    const regErrMsg = res.data?.error || res.data?.message || '';
    const regDisplay = (regErrMsg && !regErrMsg.includes('Session expir') && !regErrMsg.includes('TOKEN_EXPIRED'))
      ? regErrMsg
      : 'Erreur lors de la création du compte. Réessayez.';
    showError('register-error', regDisplay);
  }
}


// ─── VÉRIFICATION DU TÉLÉPHONE PAR OTP ────────────────────────────────────────
// Logique métier : public/otp.js (contrat backend réel : voir son en-tête).
// Ici, uniquement le câblage avec les conventions existantes de la PWA :
// API.post pour le transport, showScreen/showError pour l'affichage,
// initDashboard pour l'ouverture de session.
const Otp = window.OmniSmsOtp;

const otpFlow = Otp.createOtpFlow({
  client: Otp.createOtpClient({
    request: (path, body) => API.post(path, body),
  }),
  store: Otp.createPendingStore(window.localStorage),
  // OUVERTURE DE SESSION : appelée SEULEMENT quand le serveur a confirmé la
  // vérification et renvoyé un jeton d'accès.
  onSession: ({ token, user }) => {
    State.token = token;
    State.user  = user || State.user || {};
    localStorage.setItem('auth_token', token);
    localStorage.setItem('user_data', JSON.stringify(State.user));
    showScreen('screen-dashboard');
    initDashboard();
  },
  onUpdate: renderOtpScreen,
});

/**
 * Analyse une réponse d'authentification (inscription, connexion, Google).
 * Si le serveur exige la vérification du numéro, l'écran OTP prend la main
 * et AUCUNE session n'est ouverte.
 *
 * @returns {boolean} `true` si l'écran de vérification a pris la main.
 */
function otpBegin(authResponse, origin, isSignup) {
  const res = otpFlow.begin(authResponse, { isSignup, origin });
  if (!res.required) return false;

  showScreen('screen-otp');
  // Premier envoi du code, une seule fois à l'ouverture de l'écran.
  otpFlow.resend();
  return true;
}

/** Rendu de l'écran à partir de l'état du parcours (jamais du code saisi). */
function renderOtpScreen(state) {
  const phoneEl = document.getElementById('otp-phone');
  if (phoneEl && state.pending) phoneEl.textContent = Otp.maskPhone(state.pending.phone);

  const errorEl = document.getElementById('otp-error');
  if (errorEl) {
    errorEl.textContent = state.error || '';
    errorEl.style.display = state.error ? 'block' : 'none';
  }

  const resendBtn = document.getElementById('otp-resend-btn');
  if (resendBtn) {
    const wait = state.resendWait;
    resendBtn.disabled = wait > 0 || state.sending;
    resendBtn.textContent = state.sending
      ? 'Envoi en cours…'
      : (wait > 0 ? `Renvoyer un code dans ${wait} s` : 'Renvoyer un code');
  }

  const submitBtn = document.getElementById('otp-submit-btn');
  if (submitBtn) submitBtn.disabled = !!state.verifying;
}

/** Soumission du code : le code ne quitte pas cette fonction. */
async function otpSubmitCode() {
  const input   = document.getElementById('otp-code');
  const code    = (input && input.value ? input.value : '').trim();
  const errorEl = document.getElementById('otp-error');

  if (code.length !== Otp.CONTRACT.codeLength) {
    if (errorEl) {
      errorEl.textContent = `Saisissez les ${Otp.CONTRACT.codeLength} chiffres du code.`;
      errorEl.style.display = 'block';
    }
    return;
  }

  const verified = await otpFlow.verify(code);
  // En cas d'échec le champ est vidé pour permettre une nouvelle saisie ;
  // en cas de succès onSession() a déjà basculé sur le tableau de bord.
  if (!verified && input) input.value = '';
}

async function otpResendCode() {
  const input = document.getElementById('otp-code');
  if (input) input.value = '';
  await otpFlow.resend();
}

/** Abandon : retour à la connexion, aucune session ouverte. */
function otpCancelVerification() {
  otpFlow.cancel();
  showScreen('screen-login');
}

function logout() {
  // Marquer comme déconnecté AVANT tout pour bloquer les requêtes résiduelles
  State._loggedOut = true;

  // Arrêter tous les timers et Socket.IO
  clearInterval(State.pollTimer);
  State.pollTimer = null;
  if (_socket) { try { _socket.disconnect(); } catch (_) {} _socket = null; }
  // Un flux Google en cours ne doit pas survivre à la déconnexion
  try { _stopGoogleContactsWatcher(); } catch (_) {}
  State._googleBusy = false;
  State._googleWin  = null;

  // Vider l'état en mémoire
  State.token          = null;
  State.user           = null;
  State.conversations  = [];
  State.contacts       = [];
  State.groups         = [];
  State.activeConvId   = null;
  State.activeConvMsgs = [];
  State.activeConvInfo = null;
  State.isRecording    = false;

  // Vider le stockage local
  localStorage.removeItem('auth_token');
  localStorage.removeItem('user_data');
  // Une vérification en attente ne survit pas à une déconnexion.
  try { otpFlow.cancel(); } catch (_) {}
  localStorage.removeItem('leekpay_pending');
  sessionStorage.clear();

  // Nettoyer les caches Service Worker pour forcer rechargement propre
  if ('caches' in window) {
    caches.keys().then(keys => keys.forEach(k => caches.delete(k))).catch(() => {});
  }

  // Réinitialiser les formulaires pour éviter tout résidu
  const loginErr    = document.getElementById('login-error');
  const registerErr = document.getElementById('register-error');
  if (loginErr)    { loginErr.textContent    = ''; loginErr.style.display    = 'none'; }
  if (registerErr) { registerErr.textContent = ''; registerErr.style.display = 'none'; }

  showScreen('screen-login');

  // Réarmer _loggedOut après un délai pour permettre une reconnexion immédiate
  // (les appels résiduels en vol arrivent dans les ~5s après logout)
  setTimeout(() => { State._loggedOut = false; }, 5000);
}

// ─── DASHBOARD ────────────────────────────────────────────────────────────────
function initDashboard() {
  if (!State.token) { showScreen('screen-login'); return; }
  // S'assurer que le flag déconnexion est réinitialisé à chaque connexion
  State._loggedOut = false;
  showScreen('screen-dashboard');
  renderUserInfo();
  switchTab('messages');
  startPolling();
  // Rafraîchir le profil depuis l'API pour synchroniser avatar, username, etc.
  refreshUserProfile();
  // Tenter connexion Socket.IO (dépend du chargement du script io)
  if (typeof io !== 'undefined') {
    initSocketIO();
  } else {
    // Charger socket.io dynamiquement
    const s = document.createElement('script');
    s.src = `${API_BASE}/socket.io/socket.io.js`;
    s.onload = () => initSocketIO();
    s.onerror = () => console.warn('[Socket.IO] Script non chargé : polling uniquement');
    document.head.appendChild(s);
  }
}

/**
 * Rafraîchit le profil utilisateur depuis GET /api/me
 * et met à jour State.user + localStorage + UI.
 * Appelé au démarrage du dashboard et après chaque saveProfile().
 */
async function refreshUserProfile() {
  // Ne pas tenter si déconnecté ou sans token
  if (!State.token || State._loggedOut) return;
  try {
    const data = await API.get('/api/me');
    // Vérifier à nouveau après la réponse (peut avoir été déconnecté entre-temps)
    if (!data || !State.token || State._loggedOut) return;
    // Merge: keep local data but overwrite with fresh server data
    State.user = { ...(State.user || {}), ...data };
    localStorage.setItem('user_data', JSON.stringify(State.user));
    renderUserInfo();
    // Si les paramètres sont ouverts, re-rendre pour afficher les nouvelles valeurs
    if (State.currentTab === 'settings') renderSettings();
  } catch (_) {
    // Silently fail : stale local data is acceptable
  }
}

function renderUserInfo() {
  const name = State.user?.name || State.user?.email || 'Utilisateur';
  const el = document.getElementById('user-name');
  if (el) el.textContent = name;
  const av = document.getElementById('user-avatar');
  if (av) {
    if (State.user?.avatar) {
      av.innerHTML = `<img src="${escHtml(State.user.avatar)}" style="width:100%;height:100%;border-radius:50%;object-fit:cover" alt="avatar">`;
    } else {
      av.textContent = getInitials(name);
    }
    av.title = name;
  }
}

// ─── NAVIGATION ──────────────────────────────────────────────────────────────
function switchTab(tab) {
  State.currentTab = tab;
  document.querySelectorAll('.nav-btn').forEach(b => {
    b.classList.toggle('active', b.dataset.tab === tab);
  });
  document.querySelectorAll('.tab-pane').forEach(p => {
    p.classList.toggle('active', p.id === `tab-${tab}`);
  });
  // silent=true si on a déjà des données en cache (évite le spinner à chaque clic)
  if (tab === 'messages')   loadConversations(State.conversations.length > 0);
  if (tab === 'contacts')   loadContacts();
  if (tab === 'groups')     loadGroups();
  if (tab === 'settings')   renderSettings();
}

// ─── POLLING TEMPS RÉEL (10s) + SOCKET.IO ────────────────────────────────────
let _socket = null;

function startPolling() {
  clearInterval(State.pollTimer);
  // Réduire le polling à 15s si Socket.IO est connecté, 10s sinon
  const interval = _socket?.connected ? 15000 : 10000;
  State.pollTimer = setInterval(() => {
    if (State.currentTab === 'messages') loadConversations(true);
    if (State.activeConvId)             loadActiveConvMessages(true);
  }, interval);
}

function initSocketIO() {
  // Socket.IO CDN : chargé dynamiquement
  if (typeof io === 'undefined') return;
  if (_socket && _socket.connected) return;

  try {
    _socket = io(API_BASE, {
      auth    : { token: State.token },
      transports: ['websocket', 'polling'],
      reconnection: true,
      reconnectionDelay: 3000,
      reconnectionAttempts: 5,
    });

    _socket.on('connect', () => {
      console.log('[Socket.IO] Connecté:', _socket.id);
      // Rejoindre sa room personnelle
      const uid = State.user?.id || State.user?._id;
      if (uid) _socket.emit('join', { userId: uid });
      // Réduire le polling maintenant que socket est actif
      startPolling();
    });

    _socket.on('disconnect', () => {
      console.log('[Socket.IO] Déconnecté : repli sur polling 10s');
      startPolling();
    });

    // Nouveau message reçu en temps réel
    _socket.on('new_message', (msg) => {
      if (!msg) return;
      // Rafraîchir les conversations
      loadConversations(true);
      // Si la conversation active est concernée, rafraîchir les messages
      if (State.activeConvId && (
        msg.conversationId === State.activeConvId ||
        msg.groupId === State.activeConvId
      )) {
        loadActiveConvMessages(true);
      }
    });

    _socket.on('message:receive', (msg) => {
      if (!msg) return;
      // Always refresh conversation list (updates lastMessage, découvre de nouvelles conversations)
      loadConversations(true);
      // P3 FIX: Vérifier si msg.conversationId correspond à la conversation active.
      // Aussi vérifier si l'un des participants (senderId/receiverId) correspond à activeConvInfo.contactId
      // pour les cas où State.activeConvId est encore provisoire (avant le premier sendMessage).
      const activeInfo = State.activeConvInfo;
      const myId = State.user?.id || State.user?._id || '';
      const convMatches = State.activeConvId && (
        msg.conversationId === State.activeConvId ||
        // Cas: conversationId mis à jour après résolution phone→UID
        (activeInfo?.contactId && (
          msg.conversationId === [myId, activeInfo.contactId].sort().join('-') ||
          msg.senderId === activeInfo.contactId ||
          msg.receiverId === activeInfo.contactId
        ))
      );

      if (convMatches) {
        // P0 FIX: mettre à jour l'activeConvId si le serveur a fourni un ID canonique
        if (msg.conversationId && msg.conversationId !== State.activeConvId) {
          State.activeConvId = msg.conversationId;
          if (State.activeConvInfo) State.activeConvInfo.conversationId = msg.conversationId;
        }
        const currentUserId = myId;
        const normalized = {
          ...msg,
          isMe     : (msg.senderId || msg.from) === currentUserId,
          content  : msg.content || msg.text || msg.message || msg.body || '',
          timestamp: msg.timestamp || msg.createdAt || new Date().toISOString(),
        };
        // Avoid duplicate (if already loaded via HTTP poll)
        const exists = State.activeConvMsgs.some(m => (m.id || m._id) === (msg.id || msg._id));
        if (!exists) {
          State.activeConvMsgs.push(normalized);
          renderMessages();
        }
      }
    });

    // Mise à jour de transcription en temps réel (Socket.IO)
    _socket.on('transcription:update', (data) => {
      if (!data?.messageId) return;
      const msg = State.activeConvMsgs.find(m => (m.id || m._id) === data.messageId);
      if (!msg) return;

      if (data.status === 'done' && data.text) {
        msg.transcription       = data.text;
        msg.transcriptionStatus = 'done';
        renderMessages();
        showToast('Transcription terminée');
      } else if (data.status === 'processing') {
        msg.transcriptionStatus = 'processing';
        renderMessages();
      } else if (data.status === 'error') {
        msg.transcriptionStatus = 'error';
        msg.transcriptionError  = data.error;
        renderMessages();
        showToast('Transcription indisponible : ' + (data.error || 'erreur inconnue'));
      }
    });

    // SMS entrant (Cas 3)
    _socket.on('sms:inbound', (data) => {
      loadConversations(true);
      if (State.activeConvId && data.conversationId === State.activeConvId) {
        loadActiveConvMessages(true);
      }
    });

    // P4 FIX: Nouveau membre ajouté à un groupe (notifié en temps réel)
    _socket.on('group:added', (data) => {
      // Rafraîchir la liste des groupes pour voir le nouveau groupe
      loadGroups();
      if (data?.groupName) {
        showToast(`Vous avez été ajouté au groupe "${data.groupName}"`);
      }
    });

    // P7 FIX : Confirmation paiement LeekPay en temps réel
    _socket.on('payment:success', (data) => {
      console.log('[Payment] payment:success reçu via Socket.IO', data);
      // Mettre à jour l'état utilisateur immédiatement (source de vérité = backend)
      if (State.user) {
        State.user.isSubscribed = true;
        State.user.premium      = true;
      }
      // Arrêter tout polling en cours
      if (State._leekPayPollingTimer) {
        clearTimeout(State._leekPayPollingTimer);
        State._leekPayPollingTimer = null;
      }
      // Fermer la modal paiement si ouverte
      const payModal = document.getElementById('modal-payment');
      if (payModal) payModal.style.display = 'none';
      // Masquer le bandeau "S'abonner"
      const banner = document.getElementById('subscribe-banner');
      if (banner) banner.style.display = 'none';
      // Toast de confirmation
      const amount = data?.amount ? ` (${data.amount} ${data.currency || 'XOF'})` : '';
      showToast(`Paiement confirmé${amount} : OmniSMS Premium activé`);
      // Rafraîchir le profil pour synchroniser l'état premium
      setTimeout(() => loadProfile && loadProfile(), 1500);
    });

    // Synchronisation contacts OmniSMS : un nouveau user vient de s'inscrire
    _socket.on('contact:omnisms', (data) => {
      // Rafraîchir les contacts pour mettre à jour le statut OmniSMS
      if (State.currentTab === 'contacts') loadContacts();
      // Mettre à jour le statut dans le cache local si le contact est déjà présent
      if (data?.phone && State.contacts.length > 0) {
        const found = State.contacts.find(c =>
          c.phone === data.phone ||
          c.phone?.replace(/\s/g, '') === data.phone?.replace(/\s/g, '')
        );
        if (found) {
          found.isOnOmniSms      = true;
          found.userId           = data.uid;
          found.registeredUserId = data.uid;
          if (!found.name && data.name) found.name = data.name;
          renderContacts(State.contacts);
        }
      }
    });

  } catch (err) {
    console.warn('[Socket.IO] Erreur init:', err.message);
  }
}

// ─── Extraire texte du lastMessage (fixe le bug [object Object]) ──────────────
function extractLastMessage(conv) {
  const lm = conv.lastMessage;
  if (!lm) return conv.lastMessageContent || '';
  if (typeof lm === 'string') return lm;
  if (typeof lm === 'object') {
    // C'est un objet message Firestore
    if (lm.type === 'audio') return 'Message vocal';
    if (lm.type === 'image') return 'Photo';
    if (lm.type === 'file')  return 'Fichier';
    return lm.content || lm.text || lm.body || lm.message || '';
  }
  return String(lm);
}

// ─── MESSAGES : LISTE DES CONVERSATIONS ──────────────────────────────────────
async function loadConversations(silent = false) {
  // Ne rien faire si déconnecté ou sans token
  if (!State.token || State._loggedOut) return;

  // Si des conversations sont déjà en cache et qu'on est en mode silencieux,
  // afficher les données en cache d'abord pour une réponse instantanée
  if (silent && State.conversations.length > 0) {
    renderConversationList();
  }

  if (!silent && State.conversations.length === 0) {
    const listEl = document.getElementById('conversations-list') || document.getElementById('conv-list');
    if (listEl) listEl.innerHTML =
      `<div class="loading-state"><div class="spinner"></div><p>Chargement des messages...</p></div>`;
  }

  const data = await API.get('/api/messages');
  if (!data) {
    if (!silent && State.conversations.length === 0) {
      const listEl = document.getElementById('conversations-list') || document.getElementById('conv-list');
      if (listEl) listEl.innerHTML =
        `<div class="empty-state">
          <div class="empty-icon">${omniIcon('warning')}</div>
          <p>Impossible de charger les messages</p>
          <button class="btn-primary" onclick="loadConversations()">Réessayer</button>
        </div>`;
    }
    return;
  }

  const rawList = Array.isArray(data) ? data : (data.conversations || data.messages || []);

  State.conversations = rawList.sort((a, b) => {
    const ta = a.lastMessageAt || a.lastMessageTime || a.updatedAt || a.createdAt || 0;
    const tb = b.lastMessageAt || b.lastMessageTime || b.updatedAt || b.createdAt || 0;
    return new Date(tb) - new Date(ta);
  });

  renderConversationList();
}

function renderConversationList() {
  const list = document.getElementById('conversations-list') || document.getElementById('conv-list');
  if (!list) return;

  if (State.conversations.length === 0) {
    list.innerHTML = `
      <div class="empty-state">
        <div class="empty-icon">${omniIcon('chat')}</div>
        <h3>Aucune conversation</h3>
        <p>Ajoutez un contact et envoyez votre premier message.</p>
      </div>`;
    return;
  }

  list.innerHTML = State.conversations.map(conv => {
    const convId    = conv.id || conv.conversationId || conv._id;
    const isGroup   = conv.isGroup || false;
    const name      = isGroup
      ? (conv.groupName || conv.name || 'Groupe')
      : (conv.otherUserName || conv.contactName || conv.otherUserId || 'Contact');
    // FIX [object Object] : extraire le texte proprement
    const lastMsg   = extractLastMessage(conv);
    const unread    = conv.unreadCount || 0;
    const timestamp = conv.lastMessageAt || conv.lastMessageTime || conv.updatedAt || conv.createdAt;
    const timeStr   = timestamp ? formatRelativeTime(timestamp) : '';
    const otherUid  = conv.otherUserId || conv.contactId || '';
    const initials  = getInitials(name);
    const otherAvatar = conv.otherUserAvatar || conv.avatar || null;
    // Channel pill
    const isExternal = conv.channel === 'sms' || conv.isExternal;
    const channelPill = isGroup ? '' :
      (isExternal
        ? `<span class="conv-channel-pill pill-sms">SMS</span>`
        : `<span class="conv-channel-pill pill-omnisms">OmniSMS</span>`);

    const convAvatarHtml = otherAvatar && !isGroup
      ? `<div class="conv-avatar"><img src="${escHtml(otherAvatar)}" alt="${escHtml(name)}"></div>`
      : `<div class="conv-avatar" style="background:${isGroup ? 'linear-gradient(135deg,#1a3a6c,#0d2040)' : 'linear-gradient(135deg,#0a3d28,#1a6040)'}">${isGroup ? omniIcon('group') : escHtml(initials)}</div>`;

    return `
      <div class="conv-item ${unread > 0 ? 'conv-unread' : ''}"
           onclick="openConversation('${escHtml(convId)}', '${escHtml(otherUid)}', '${escHtml(name)}', ${isGroup})">
        ${convAvatarHtml}
        <div class="conv-content">
          <div class="conv-header">
            <span class="conv-name">${escHtml(name)}</span>
            ${timeStr ? `<span class="conv-time ${unread > 0 ? 'unread-time' : ''}">${timeStr}</span>` : ''}
          </div>
          <div class="conv-footer">
            <span class="conv-last-msg ${unread > 0 ? 'unread' : ''}">${channelPill}${escHtml(lastMsg || 'Démarrer une conversation')}</span>
            ${unread > 0 ? `<span class="conv-badge">${unread > 99 ? '99+' : unread}</span>` : ''}
          </div>
        </div>
      </div>`;
  }).join('');
}

// ─── CONVERSATION SCREEN ──────────────────────────────────────────────────────
function openConversation(conversationId, contactId, contactName, isGroup = false) {
  State.activeConvId   = conversationId;
  State.activeConvMsgs = [];
  State.activeConvInfo = { conversationId, contactId, contactName, isGroup };

  const conv = State.conversations.find(c => (c.id || c.conversationId || c._id) === conversationId);
  if (conv) conv.unreadCount = 0;

  const screen = document.getElementById('screen-conversation');
  if (!screen) return;

  document.getElementById('conv-screen-name').textContent  = contactName;
  // Back button id changed in new UI : support both
  const backBtn = document.getElementById('conv-back-btn') || document.getElementById('conv-screen-back');
  if (backBtn) backBtn.onclick = closeConversation;
  document.getElementById('conv-msg-input').value = '';

  // Update appbar avatar with initials
  const appbarAvatar = document.getElementById('conv-appbar-avatar');
  if (appbarAvatar) {
    const conv = State.conversations.find(c => (c.id || c.conversationId || c._id) === conversationId);
    const avatar = conv?.otherUserAvatar || conv?.avatar || null;
    if (avatar && !isGroup) {
      appbarAvatar.innerHTML = `<img src="${escHtml(avatar)}" alt="${escHtml(contactName)}">`;
    } else {
      if (isGroup) {
        appbarAvatar.innerHTML = omniIcon('group');
      } else {
        appbarAvatar.textContent = getInitials(contactName);
      }
      appbarAvatar.style.background = isGroup
        ? 'linear-gradient(135deg,#1a3a6c,#0d2040)'
        : 'linear-gradient(135deg,#0a3d28,#1a6040)';
    }
  }

  // Sub-title: show channel type
  const subEl = document.getElementById('conv-screen-sub');
  if (subEl) {
    const conv2 = State.conversations.find(c => (c.id || c.conversationId || c._id) === conversationId);
    if (isGroup) { subEl.textContent = 'Groupe'; }
    else if (conv2?.channel === 'sms' || conv2?.isExternal) { subEl.textContent = 'SMS'; }
    else { subEl.textContent = 'OmniSMS'; }
  }

  // Show members button for groups
  const membersBtn = document.getElementById('conv-members-btn');
  if (membersBtn) {
    membersBtn.style.display = isGroup ? 'flex' : 'none';
    if (isGroup) membersBtn.onclick = () => openGroupMembersModal(contactId, contactName);
  }

  showScreen('screen-conversation');
  loadActiveConvMessages();
}

async function loadActiveConvMessages(silent = false) {
  if (!State.activeConvId || !State.token || State._loggedOut) return;
  const convId = State.activeConvId;

  // Afficher les messages déjà en cache immédiatement (0ms de délai perçu)
  if (!silent && State.activeConvMsgs.length > 0) {
    renderMessages();
  } else if (!silent && State.activeConvMsgs.length === 0) {
    document.getElementById('conv-messages').innerHTML =
      `<div class="loading-state"><div class="spinner"></div></div>`;
  }

  const data = await API.get(`/api/messages/${convId}`);
  if (!data || State.activeConvId !== convId) return;

  const rawMsgs = Array.isArray(data) ? data : (data.messages || data.data || []);
  const currentUserId = State.user?.id || State.user?._id || '';

  State.activeConvMsgs = rawMsgs.map(m => ({
    ...m,
    isMe     : (m.senderId || m.from || m.userId) === currentUserId,
    content  : m.content || m.text || m.message || m.body || '',
    timestamp: m.timestamp || m.createdAt || m.sentAt || new Date().toISOString(),
  }));

  renderMessages();
}

function renderMessages() {
  const container = document.getElementById('conv-messages');
  if (!container) return;

  if (State.activeConvMsgs.length === 0) {
    container.innerHTML = `
      <div class="empty-state" style="height:100%;justify-content:center">
        <div class="empty-icon">${omniIcon('chat')}</div>
        <p>Aucun message. Envoyez le premier !</p>
      </div>`;
  } else {
    const isGroup = State.activeConvInfo?.isGroup || false;
    const myId = State.user?.id || State.user?._id || '';
    container.innerHTML = State.activeConvMsgs.map(m => {
      if (m.type === 'audio' && (m.audioUrl || m.url)) {
        return renderAudioMessage(m);
      }
      const side = m.isMe ? 'msg-me' : 'msg-them';
      const optimisticClass = m._optimistic ? ' msg-optimistic' : '';
      // Group: show sender name for messages not from me
      const senderName = (isGroup && !m.isMe && (m.senderName || m.senderId))
        ? `<span class="msg-sender-name">${escHtml(m.senderName || m.senderId?.slice(-6) || '')}</span>`
        : '';
      return `
        <div class="${side}${optimisticClass}">
          <div class="msg-bubble">
            ${senderName}
            <div class="msg-content">${escHtml(m.content)}</div>
            <div class="msg-meta">
              <span class="msg-time">${formatTime(m.timestamp)}</span>
              ${m.isMe ? `<span class="msg-status">${renderMsgStatus(m.status)}</span>` : ''}
            </div>
          </div>
        </div>`;
    }).join('');
  }

  container.scrollTop = container.scrollHeight;
}

function renderMsgStatus(status) {
  if (status === 'seen')      return '<span style="color:#4fc3f7">' + omniIcon('done_all') + '</span>';
  if (status === 'delivered') return '<span style="color:rgba(255,255,255,0.5)">' + omniIcon('done_all') + '</span>';
  if (status === 'sent')      return '<span style="color:rgba(255,255,255,0.5)">' + omniIcon('done') + '</span>';
  if (status === 'sending')   return '<span style="opacity:0.4">\u2022</span>';
  return '';
}

function renderAudioMessage(m) {
  const rawUrl    = m.audioUrl || m.url || '';
  // P2 FIX: Si l'URL est relative (commence par '/'), la résoudre sur le backend Render.
  // Sinon (data:, https://, etc.) l'utiliser directement.
  // Les data URIs base64 (≤1.5MB) fonctionnent directement dans <audio src>.
  // Les fichiers disk (/uploads/audio/…) doivent être préfixés par l'URL du backend.
  const audioUrl  = (rawUrl && rawUrl.startsWith('/') && !rawUrl.startsWith('//'))
    ? (API_BASE + rawUrl)
    : rawUrl;
  const totalSecs = m.duration || 0;
  const durFmt    = m.durationFormatted || (totalSecs ? `${Math.floor(totalSecs/60)}:${String(Math.round(totalSecs%60)).padStart(2,'0')}` : '0:00');
  const msgId     = m.id || m._id || '';
  const transcript= m.transcription || '';
  const tStatus   = m.transcriptionStatus || 'pending';
  const safeId    = escHtml(msgId);
  const safeUrl   = escHtml(audioUrl);
  const side      = m.isMe ? 'msg-me' : 'msg-them';
  const optimistic= m._optimistic ? ' msg-optimistic' : '';

  // Generate fake waveform bars (visual only)
  const barHeights = [30,50,70,45,80,60,35,65,90,55,40,75,50,30,60,45,70,55,40,65];
  const barsHtml = barHeights.map(h =>
    `<div class="audio-bar" style="height:${h}%"></div>`
  ).join('');

  return `
    <div class="${side}${optimistic}" id="msg-${safeId}">
      <div class="msg-bubble audio-bubble">
        <div class="audio-player-row">
          <button class="audio-play-btn" id="playbtn-${safeId}" onclick="toggleAudioWA('${safeId}')" title="Lecture/Pause">\u25b6</button>
          <audio id="audio-${safeId}" src="${safeUrl}" preload="metadata"
                 onended="onAudioEnded('${safeId}')"
                 ontimeupdate="onAudioTimeUpdate('${safeId}')"
                 onloadedmetadata="onAudioMeta('${safeId}')"></audio>
          <div class="audio-waveform">
            <div class="audio-bars">${barsHtml}</div>
            <input type="range" class="audio-seek" id="prog-${safeId}" value="0" min="0" max="100" step="0.1"
                   oninput="seekAudio('${safeId}', this.value)">
          </div>
        </div>
        <div style="display:flex;align-items:center;justify-content:space-between;gap:8px">
          <span class="audio-duration" id="cur-${safeId}">0:00</span>
          <span class="audio-duration" id="dur-${safeId}">${escHtml(durFmt)}</span>
          <div style="display:flex;gap:6px;align-items:center">
            ${msgId && tStatus !== 'done' ? `<button class="transcription-btn" id="transcbtn-${safeId}" onclick="requestTranscription('${safeId}')"">${omniIcon('description')} Transcrire</button>` : ''}
            ${audioUrl ? `<a class="transcription-btn" href="${safeUrl}" download title="T\u00e9l\u00e9charger">\u2913</a>` : ''}
          </div>
        </div>
        ${transcript
          ? `<div class="transcription-block"><p class="transcription-text">\u201c${escHtml(transcript)}\u201d</p></div>`
          : tStatus === 'processing'
            ? `<div class="transcription-block"><p class="transcription-text" style="opacity:.6">\u23f3 Transcription en cours\u2026</p></div>`
            : tStatus === 'error'
              ? `<div class="transcription-block"><p class="transcription-text" style="opacity:.5;color:var(--error)">${omniIcon('warning')} Transcription indisponible</p></div>`
              : ''
        }
        <div class="msg-meta" style="margin-top:6px">
          <span class="msg-time">${formatTime(m.timestamp)}</span>
          ${m.isMe ? `<span class="msg-status">${renderMsgStatus(m.status)}</span>` : ''}
        </div>
      </div>
    </div>`;
}

function resetPlayBtn(audioId) {
  const audio = document.getElementById(audioId);
  if (audio) {
    audio.currentTime = 0;
    const btn = audio.previousElementSibling;
    if (btn) btn.textContent = '▶';
  }
}

// ─── WHATSAPP-STYLE AUDIO PLAYER ─────────────────────────────────────────────
function fmtAudioTime(s) {
  if (!s || isNaN(s)) return '0:00';
  return Math.floor(s/60)+':'+String(Math.floor(s%60)).padStart(2,'0');
}
function toggleAudioWA(id) {
  const audio = document.getElementById('audio-'+id);
  const btn   = document.getElementById('playbtn-'+id);
  if (!audio || !btn) return;
  if (audio.paused) {
    document.querySelectorAll('audio').forEach(a => { if (a !== audio) { a.pause(); a.currentTime=0; } });
    document.querySelectorAll('.audio-play-btn').forEach(b => { if (b.id !== 'playbtn-'+id) b.innerHTML=omniIcon('play_arrow'); });
    audio.play().catch(()=>{});
    btn.innerHTML = omniIcon('pause');
  } else {
    audio.pause();
    btn.innerHTML = omniIcon('play_arrow');
  }
}
function onAudioEnded(id) {
  const btn  = document.getElementById('playbtn-'+id);
  const prog = document.getElementById('prog-'+id);
  if (btn)  btn.innerHTML  = omniIcon('play_arrow');
  if (prog) prog.value     = 0;
  const cur = document.getElementById('cur-'+id);
  if (cur)  cur.textContent = '0:00';
}
function onAudioTimeUpdate(id) {
  const audio = document.getElementById('audio-'+id);
  if (!audio || !audio.duration) return;
  const pct  = (audio.currentTime / audio.duration) * 100;
  const prog = document.getElementById('prog-'+id);
  if (prog) prog.value = pct;
  const cur  = document.getElementById('cur-'+id);
  if (cur)  cur.textContent = fmtAudioTime(audio.currentTime);
}
function onAudioMeta(id) {
  const audio = document.getElementById('audio-'+id);
  if (!audio) return;
  const dur = document.getElementById('dur-'+id);
  if (dur && audio.duration && !isNaN(audio.duration)) dur.textContent = fmtAudioTime(audio.duration);
}
function seekAudio(id, pct) {
  const audio = document.getElementById('audio-'+id);
  if (audio && audio.duration) audio.currentTime = (pct/100)*audio.duration;
}
// Legacy compat
function toggleAudio(audioId, btn) { toggleAudioWA(audioId.replace('audio-','')); }
function resetPlayBtn(audioId) { onAudioEnded(audioId.replace('audio-','')); }
async function requestTranscription(msgId) {
  if (!msgId) return;
  const btn = document.querySelector(`#transcbtn-${msgId}`);
  if (btn) { btn.textContent = '⏳'; btn.disabled = true; }

  // Afficher "Transcription en cours..." dans la bulle
  const msg = State.activeConvMsgs.find(m => (m.id || m._id) === msgId);
  if (msg) { msg.transcriptionStatus = 'processing'; renderMessages(); }

  // Lancer la transcription via audio.v2
  const res = await API.post(`/api/audio/transcribe/${msgId}`, { language: 'fr' });

  if (!res.ok) {
    showToast('Impossible de lancer la transcription.');
    if (msg) { msg.transcriptionStatus = 'pending'; renderMessages(); }
    const btn2 = document.querySelector(`#transcbtn-${msgId}`);
    if (btn2) { btn2.innerHTML = omniIcon('description') + ' Transcrire'; btn2.disabled = false; }
    return;
  }

  showToast('Transcription en cours…');

  // Polling de résultat : max 40 tentatives × 3s = 120s max
  // Le Socket.IO peut aussi livrer le résultat en temps réel
  let attempts = 0;
  const MAX_ATTEMPTS = 40;   // 120s total
  const POLL_INTERVAL = 3000;

  const poll = setInterval(async () => {
    attempts++;

    // Timeout: arrêter après 120s
    if (attempts > MAX_ATTEMPTS) {
      clearInterval(poll);
      // Vérifier le statut final avant d'afficher une erreur
      const finalData = await API.get(`/api/audio/${msgId}`);
      if (finalData?.transcriptionStatus === 'error') {
        if (msg) { msg.transcriptionStatus = 'error'; renderMessages(); }
        showToast('Transcription indisponible (timeout 120s).');
      } else if (finalData?.transcriptionStatus !== 'done') {
        if (msg) { msg.transcriptionStatus = 'error'; renderMessages(); }
        showToast('Transcription indisponible.');
      }
      return;
    }

    // Vérifier le résultat
    let transcriptText = null;
    let isError = false;

    const audioData = await API.get(`/api/audio/${msgId}`);
    if (audioData?.transcriptionStatus === 'done' && audioData?.transcription) {
      transcriptText = audioData.transcription;
    } else if (audioData?.transcriptionStatus === 'error') {
      isError = true;
    }

    if (isError) {
      clearInterval(poll);
      if (msg) { msg.transcriptionStatus = 'error'; renderMessages(); }
      showToast('Transcription indisponible : ' + (audioData?.transcriptionError || 'erreur'));
      return;
    }

    if (transcriptText) {
      clearInterval(poll);
      // Mettre à jour le message en mémoire
      if (msg) {
        msg.transcription       = transcriptText;
        msg.transcriptionStatus = 'done';
      }
      renderMessages();
      showToast('Transcription terminée');
    }
  }, POLL_INTERVAL);
}

async function sendMessage() {
  console.log('[DEBUG_SEND] PWA button pressed');
  const input = document.getElementById('conv-msg-input');
  const text  = input.value.trim();
  console.log('[DEBUG_SEND] content=', text, ' activeInfo=', State.activeConvInfo);
  if (!text || !State.activeConvInfo) {
    console.log('[DEBUG_SEND] abort - empty text or no activeConvInfo');
    return;
  }

  const { conversationId, contactId, isGroup } = State.activeConvInfo;
  console.log('[DEBUG_SEND] receiverId(contactId)=', contactId, ' conversationId=', conversationId, ' isGroup=', isGroup);
  console.log('[DEBUG_SEND] API URL=', API_BASE + '/api/messages/send');
  console.log('[DEBUG_SEND] calling API POST /api/messages/send');
  input.value = '';

  const optimisticMsg = {
    isMe: true, content: text, timestamp: new Date().toISOString(), _optimistic: true, status: 'sending',
  };
  State.activeConvMsgs.push(optimisticMsg);
  renderMessages();

  let res;
  try {
    if (isGroup) {
      console.log('[DEBUG_SEND] isGroup true, POST /groups/'+contactId+'/messages');
      res = await API.post(`/groups/${contactId}/messages`, { content: text });
    } else {
      console.log('[DEBUG_SEND] HTTP request started POST', API_BASE + '/api/messages/send', 'payload', { receiverId: contactId, content: text });
      res = await API.post('/api/messages/send', { receiverId: contactId, content: text });
    }
    console.log('[DEBUG_SEND] HTTP response', res);
  } catch(e) {
    console.log('[DEBUG_SEND] exception', e);
    res = null;
  }

  if (res && res.ok) {
    // P0 FIX: Si le serveur a utilisé un conversationId différent (après résolution phone→UID),
    // mettre à jour State.activeConvId ET State.activeConvInfo avec l'ID canonique.
    const realMsg = res.data?.message || res.data;
    // Lire le conversationId canonique depuis la racine de la réponse OU depuis le message
    const serverConvId = res.data?.conversationId || realMsg?.conversationId;
    if (serverConvId && serverConvId !== State.activeConvId) {
      // Le backend a calculé un conversationId canonique différent du provisoire
      // Mettre à jour l'état pour que les futurs Socket.IO events soient correctement matchés
      State.activeConvId = serverConvId;
      if (State.activeConvInfo) State.activeConvInfo.conversationId = serverConvId;
    }

    if (realMsg && (realMsg.id || realMsg._id)) {
      const currentUserId = State.user?.id || State.user?._id || '';
      const normalized = {
        ...realMsg,
        isMe     : (realMsg.senderId || realMsg.from) === currentUserId,
        content  : realMsg.content || text,
        timestamp: realMsg.timestamp || realMsg.createdAt || new Date().toISOString(),
      };
      // Remplacer le message optimiste
      const optIdx = State.activeConvMsgs.findIndex(m => m._optimistic);
      if (optIdx >= 0) State.activeConvMsgs.splice(optIdx, 1, normalized);
      else State.activeConvMsgs.push(normalized);
      renderMessages();
    } else {
      // Fallback: supprimer l'optimiste et recharger
      State.activeConvMsgs = State.activeConvMsgs.filter(m => !m._optimistic);
    }
    const activeId = State.activeConvId;
    const conv = State.conversations.find(c => (c.id || c.conversationId || c._id) === activeId);
    if (conv) {
      conv.lastMessage    = text;
      conv.lastMessageAt  = new Date().toISOString();
    }
    setTimeout(() => loadActiveConvMessages(true), 500);
  } else {
    State.activeConvMsgs = State.activeConvMsgs.filter(m => !m._optimistic);
    renderMessages();
    showToast('Échec de l\'envoi. Réessayez.');
  }
}

function closeConversation() {
  State.activeConvId   = null;
  State.activeConvInfo = null;
  State.activeConvMsgs = [];
  if (State.isRecording) stopRecording(false);
  showScreen('screen-dashboard');
  if (State.currentTab === 'messages') renderConversationList();
}

// ─── VOICE MESSAGES ───────────────────────────────────────────────────────────
async function startRecording() {
  if (State.isRecording) { stopRecording(true); return; }

  if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
    showToast('Enregistrement audio non supporté sur cet appareil.');
    return;
  }

  try {
    const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
    State.audioChunks = [];
    State.isRecording = true;

    const options = { mimeType: 'audio/webm;codecs=opus' };
    if (!MediaRecorder.isTypeSupported(options.mimeType)) {
      delete options.mimeType; // fallback
    }
    State.mediaRecorder = new MediaRecorder(stream, options);

    State.mediaRecorder.ondataavailable = e => {
      if (e.data && e.data.size > 0) State.audioChunks.push(e.data);
    };

    State.mediaRecorder.onstop = () => {
      stream.getTracks().forEach(t => t.stop());
    };

    State.mediaRecorder.start(250);

    // Update mic button
    const micBtn = document.getElementById('mic-btn');
    if (micBtn) { micBtn.innerHTML = omniIcon('stop'); micBtn.classList.add('recording'); }

    // Timer
    State.recordingSeconds = 0;
    const timerEl = document.getElementById('recording-timer');
    if (timerEl) timerEl.style.display = 'inline';
    State.recordingTimer = setInterval(() => {
      State.recordingSeconds++;
      if (timerEl) timerEl.textContent = formatRecordingTime(State.recordingSeconds);
      if (State.recordingSeconds >= 300) stopRecording(true); // max 5 min
    }, 1000);

  } catch(err) {
    State.isRecording = false;
    showToast('Impossible d\'accéder au microphone : ' + (err.message || err.name));
  }
}

function formatRecordingTime(secs) {
  const m = Math.floor(secs / 60);
  const s = secs % 60;
  return `${m}:${String(s).padStart(2, '0')}`;
}

function stopRecording(send = true) {
  clearInterval(State.recordingTimer);
  State.isRecording = false;

  const micBtn  = document.getElementById('mic-btn');
  const timerEl = document.getElementById('recording-timer');
  if (micBtn)  { micBtn.innerHTML = omniIcon('mic'); micBtn.classList.remove('recording'); }
  if (timerEl) { timerEl.style.display = 'none'; timerEl.textContent = '0:00'; }

  if (!State.mediaRecorder) return;

  State.mediaRecorder.onstop = async () => {
    const stream = State.mediaRecorder.stream;
    if (stream) stream.getTracks().forEach(t => t.stop());

    if (send && State.audioChunks.length > 0) {
      await uploadVoiceMessage();
    }
    State.audioChunks  = [];
    State.mediaRecorder = null;
  };

  try {
    if (State.mediaRecorder.state !== 'inactive') State.mediaRecorder.stop();
  } catch (_) {}
}

async function uploadVoiceMessage() {
  if (!State.activeConvInfo || State.audioChunks.length === 0) return;

  showToast('Envoi du message vocal...');
  const mimeType = State.audioChunks[0]?.type || 'audio/webm';
  const ext      = mimeType.includes('ogg') ? 'ogg' : mimeType.includes('mp4') ? 'mp4' : 'webm';
  const blob     = new Blob(State.audioChunks, { type: mimeType });
  const formData = new FormData();
  formData.append('audio', blob, `voice_${Date.now()}.${ext}`);

  const uploadRes = await API.postForm('/api/audio/upload', formData);

  if (!uploadRes.ok) {
    showToast('Échec de l\'upload audio.');
    return;
  }

  const { id: audioId, url: rawAudioUrl, duration, durationFormatted } = uploadRes.data;
  // P2 FIX: Résoudre l'URL audio immédiatement après l'upload pour la bulle optimiste
  // Si l'URL est relative (/uploads/audio/...), préfixer avec API_BASE
  const audioUrl = (rawAudioUrl && rawAudioUrl.startsWith('/') && !rawAudioUrl.startsWith('//'))
    ? (API_BASE + rawAudioUrl)
    : (rawAudioUrl || '');

  // Injecter immédiatement une bulle optimiste dans la conversation
  const currentUserId = State.user?.id || State.user?._id || '';
  const tempMsgId = `temp-audio-${Date.now()}`;
  const optimisticAudio = {
    id               : tempMsgId,
    _optimistic      : true,
    senderId         : currentUserId,
    isMe             : true,
    type             : 'audio',
    audioUrl         : audioUrl,
    url              : audioUrl,
    duration         : duration || null,
    durationFormatted: durationFormatted || null,
    content          : null,
    status           : 'sending',
    transcriptionStatus: 'pending',
    timestamp        : new Date().toISOString(),
    createdAt        : new Date().toISOString(),
  };
  State.activeConvMsgs.push(optimisticAudio);
  renderMessages();

  // Envoyer comme message in-app
  const { contactId, isGroup, conversationId } = State.activeConvInfo;
  let res;
  if (isGroup) {
    res = await API.post(`/groups/${contactId}/messages`, {
      content: '', type: 'audio', audioUrl, duration,
    });
  } else {
    // P2 FIX: Envoyer le rawAudioUrl (URL originale depuis le serveur) au backend,
    // pas l'URL préfixée par API_BASE (le backend stocke l'URL relative ou la data URI).
    res = await API.post('/api/messages/send', {
      receiverId: contactId, content: '', type: 'audio', audioUrl: rawAudioUrl || audioUrl, duration,
    });
  }

  if (res?.ok) {
    // P0 FIX: Mettre à jour le conversationId si le serveur en retourne un différent
    const serverConvId = res.data?.conversationId || res.data?.message?.conversationId;
    if (serverConvId && serverConvId !== State.activeConvId) {
      State.activeConvId = serverConvId;
      if (State.activeConvInfo) State.activeConvInfo.conversationId = serverConvId;
    }
    // Remplacer le message optimiste par le vrai message
    const realMsg = res.data?.message || res.data;
    const optIdx = State.activeConvMsgs.findIndex(m => m.id === tempMsgId);
    if (optIdx >= 0 && realMsg && (realMsg.id || realMsg._id)) {
      const normalized = {
        ...realMsg,
        isMe             : true,
        audioUrl         : audioUrl,   // Garder l'URL préfixée par API_BASE pour le player local
        url              : audioUrl,
        type             : 'audio',
        duration         : duration || null,
        durationFormatted: durationFormatted || null,
        status           : 'sent',
        timestamp        : realMsg.createdAt || new Date().toISOString(),
      };
      State.activeConvMsgs.splice(optIdx, 1, normalized);
    } else if (optIdx >= 0) {
      // Mettre à jour le statut du message optimiste
      State.activeConvMsgs[optIdx].status = 'sent';
      State.activeConvMsgs[optIdx]._optimistic = false;
    }
    renderMessages();
    showToast('Message vocal envoyé !');
    // Rafraîchir en arrière-plan pour s'assurer de la synchronisation
    setTimeout(() => loadActiveConvMessages(true), 1000);
  } else {
    // Supprimer le message optimiste en cas d'erreur
    State.activeConvMsgs = State.activeConvMsgs.filter(m => m.id !== tempMsgId);
    renderMessages();
    showToast('Message vocal uploadé mais envoi échoué.');
  }
}

// ─── CONTACTS ─────────────────────────────────────────────────────────────────
async function loadContacts() {
  document.getElementById('contacts-list').innerHTML =
    `<div class="loading-state"><div class="spinner"></div><p>Chargement...</p></div>`;

  const data = await API.get('/api/contacts');
  State.contacts = Array.isArray(data) ? data : (data?.contacts || []);
  renderContacts(State.contacts);
}

function renderContacts(contacts) {
  const list = document.getElementById('contacts-list');
  if (!list) return;

  if (contacts.length === 0) {
    list.innerHTML = `
      <div class="empty-state">
        <div class="empty-icon">${omniIcon('person')}</div>
        <h3>Aucun contact</h3>
        <p>Ajoutez votre premier contact ou importez vos contacts.</p>
      </div>`;
    return;
  }

  const omniContacts = contacts.filter(c => c.isOnOmniSms || c.userId || c.registeredUserId);
  const smsContacts  = contacts.filter(c => !c.isOnOmniSms && !c.userId && !c.registeredUserId);

  function contactItem(c) {
    const name  = c.name || c.displayName || c.phone || 'Contact';
    const phone = c.phone || c.phoneNumber || '';
    const uid   = c.userId || c.registeredUserId || '';
    const avatar= c.avatar || null;
    const isOmni = !!(c.isOnOmniSms || uid);
    // v3.3 : TOUS les contacts sont ouverts : le frontend ne bloque jamais
    // Si OmniSMS → ouvrir par uid, sinon → ouvrir par téléphone (backend décide du canal)
    const onclick = isOmni
      ? `openContactConversation('${escHtml(uid)}', '${escHtml(name)}')`
      : `openContactByPhone('${escHtml(phone)}', '${escHtml(name)}')`;
    const initials = getInitials(name);
    const avatarHtml = avatar
      ? `<div class="contact-avatar contact-avatar-img"><img src="${escHtml(avatar)}" alt="${escHtml(name)}" style="width:100%;height:100%;border-radius:50%;object-fit:cover"></div>`
      : `<div class="contact-avatar" style="background:${isOmni ? 'linear-gradient(135deg,#0a3d28,#1a6040)' : 'linear-gradient(135deg,#2a2a1a,#4a3a0a)'}">${escHtml(initials)}</div>`;
    return `
      <div class="contact-item ${isOmni ? '' : 'contact-sms-only'}" onclick="${onclick}">
        ${avatarHtml}
        <div class="contact-info">
          <div class="contact-name">${escHtml(name)}</div>
          <div class="contact-phone">${escHtml(phone)}</div>
        </div>
        <div class="contact-actions">
          ${isOmni ? '<span class="badge-registered">OmniSMS</span>' : '<span class="badge-sms">SMS</span>'}
          <button class="btn-icon" onclick="event.stopPropagation();confirmDeleteContact('${escHtml(phone)}','${escHtml(name)}')" title="Supprimer" aria-label="Supprimer le contact" style="font-size:0.9rem;opacity:0.6">${omniIcon('delete')}</button>
        </div>
      </div>`;
  }

  let html = '';
  if (omniContacts.length > 0) {
    html += `<div class="contacts-section-header">OmniSMS : ${omniContacts.length} utilisateur(s)</div>`;
    html += omniContacts.map(contactItem).join('');
  }
  if (smsContacts.length > 0) {
    html += `<div class="contacts-section-header contacts-section-sms">SMS : ${smsContacts.length} contact(s)</div>`;
    html += smsContacts.map(contactItem).join('');
  }

  list.innerHTML = html;
}

function openContactConversation(otherUserId, contactName) {
  if (!otherUserId || otherUserId === 'null' || otherUserId === 'undefined') {
    // Fallback : si on n'a pas d'uid, ouvrir par téléphone (montré comme SMS)
    showToast('Ouverture de la conversation...');
    return;
  }
  const myId = State.user?.id || State.user?._id || '';
  const parts = [myId, otherUserId].sort();
  const conversationId = parts.join('-');
  openConversation(conversationId, otherUserId, contactName, false);
}

// v4.4 : P0 FIX: Résoudre phone→UID avant de construire le conversationId.
// Le conversationId DOIT toujours être sort([UID_A, UID_B]).join('-').
// Utiliser /api/contacts/check/:phone pour obtenir l'UID réel de B.
// Si B n'est pas sur OmniSMS : utiliser Infobip SMS (contactId = phone E.164).
async function openContactByPhone(phone, contactName) {
  if (!phone) { showToast('Numéro de téléphone manquant'); return; }

  const myId = State.user?.id || State.user?._id || '';
  const normalizedPhone = phone.replace(/\s/g, '');

  // Tenter de résoudre le numéro vers un UID OmniSMS
  try {
    const checkData = await API.get(`/api/contacts/check/${encodeURIComponent(normalizedPhone)}`);
    if (checkData && checkData.isRegistered && checkData.uid) {
      // B est sur OmniSMS → conversationId déterministe à partir des UIDs
      const uid = checkData.uid;
      const conversationId = [myId, uid].sort().join('-');
      openConversation(conversationId, uid, contactName || checkData.name || phone, false);
      return;
    }
  } catch (_) {
    // Silencieux : continuer vers le fallback SMS
  }

  // B n'est pas sur OmniSMS (ou erreur réseau) → SMS Infobip
  // Le backend décidera du canal. contactId = numéro de téléphone.
  // conversationId sera l'ID externe (ext-{ownerUid}-{e164}) côté backend.
  // Ici on utilise un ID provisoire ; le vrai sera mis à jour depuis la liste des conversations.
  const conversationId = [myId, normalizedPhone].sort().join('-');
  openConversation(conversationId, normalizedPhone, contactName || phone, false);
}

function searchContacts(q) {
  const filtered = State.contacts.filter(c => {
    const name  = (c.name || c.displayName || '').toLowerCase();
    const phone = (c.phone || c.phoneNumber || '').toLowerCase();
    return name.includes(q.toLowerCase()) || phone.includes(q.toLowerCase());
  });
  renderContacts(filtered);
}

async function addContact(name, phone) {
  if (!name || !phone) { showToast('Nom et téléphone requis'); return; }
  setLoading('add-contact-btn', true, 'Ajouter');
  const res = await API.post('/api/contacts/add', { name, phone });
  setLoading('add-contact-btn', false, 'Ajouter');
  if (res.ok) {
    closeModal('modal-add-contact');
    document.getElementById('contact-name').value  = '';
    document.getElementById('contact-phone').value = '';
    showToast('Contact ajouté !');
    loadContacts();
  } else {
    showToast(res.data.message || 'Erreur lors de l\'ajout');
  }
}

async function confirmDeleteContact(phone, name) {
  if (!confirm(`Supprimer ${name} ?`)) return;
  const res = await API.delete(`/api/contacts/${encodeURIComponent(phone)}`);
  if (res.ok) { showToast('Contact supprimé'); loadContacts(); }
  else         showToast('Erreur lors de la suppression');
}

// ─── CONTACT PICKER (fallback silencieux vers VCF) ───────────────────────────
async function importWithContactPicker() {
  if ('contacts' in navigator && 'ContactsManager' in window) {
    try {
      const props    = ['name', 'tel'];
      const selected = await navigator.contacts.select(props, { multiple: true });
      const contacts = selected.map(c => ({
        name:  c.name?.[0] || 'Contact',
        phone: c.tel?.[0]  || '',
      })).filter(c => c.phone);
      if (contacts.length === 0) { showToast('Aucun contact sélectionné'); return; }
      await syncContacts(contacts);
    } catch(e) {
      if (e.name !== 'AbortError') {
        // Fallback silencieux vers VCF : pas de message d'erreur
        triggerVcfImport();
      }
    }
  } else {
    // Fallback silencieux : proposer l'import VCF sans toast d'erreur
    triggerVcfImport();
  }
}

function triggerVcfImport() {
  const vcfInput = document.getElementById('vcf-import-input');
  if (vcfInput) vcfInput.click();
}

// ─── VCF IMPORT ───────────────────────────────────────────────────────────────
function parseVCF(text) {
  const contacts = [];
  const unfolded = text.replace(/\r\n[ \t]/g, '').replace(/\r\n/g, '\n');
  const vcards   = unfolded.split(/BEGIN:VCARD/i).slice(1);

  for (const card of vcards) {
    let name  = '';
    let phone = '';
    const lines = card.split('\n');
    for (const line of lines) {
      const l = line.trim();
      if (!l || l.toUpperCase() === 'END:VCARD') continue;
      const fnMatch = l.match(/^FN(?:;[^:]*)?:(.*)/i);
      if (fnMatch) { name = fnMatch[1].trim().replace(/\\,/g, ','); continue; }
      const nMatch = l.match(/^N(?:;[^:]*)?:(.*)/i);
      if (nMatch && !name) {
        const parts = nMatch[1].split(';');
        const last  = (parts[0] || '').trim();
        const first = (parts[1] || '').trim();
        name = [first, last].filter(Boolean).join(' ');
        continue;
      }
      const telMatch = l.match(/^TEL(?:;[^:]*)?:(.*)/i);
      if (telMatch && !phone) {
        phone = telMatch[1].trim().replace(/\s+/g, '');
      }
    }
    if (phone) contacts.push({ name: name || phone, phone });
  }
  return contacts;
}

function handleVCFFile(file) {
  if (!file) return;
  const reader = new FileReader();
  reader.onload = async e => {
    const contacts = parseVCF(e.target.result);
    if (contacts.length === 0) { showToast('Aucun contact trouvé dans le fichier VCF'); return; }
    showToast(`${contacts.length} contact(s) trouvé(s) : synchronisation...`);
    await syncContacts(contacts);
  };
  reader.readAsText(file);
}

async function syncContacts(contacts) {
  if (!contacts.length) return;
  showToast('Synchronisation en cours...');

  const res = await API.post('/api/contacts/sync', { contacts, country: 'BF' });
  if (res.ok) {
    const d = res.data;
    const omni = d.registeredOnOmniSms || 0;
    const sms  = d.smsOnly || 0;
    showToast(`${omni} OmniSMS · ${sms} SMS uniquement`);
    if (d.contacts && d.contacts.length > 0) {
      State.contacts = d.contacts;
      renderContacts(State.contacts);
    } else {
      loadContacts();
    }
  } else {
    let added = 0;
    for (const c of contacts) {
      const r = await API.post('/api/contacts/add', { name: c.name, phone: c.phone });
      if (r.ok) added++;
    }
    showToast(`${added} contact(s) synchronisé(s)`);
    loadContacts();
  }
}

// ─── GOOGLE AUTH & GOOGLE CONTACTS ───────────────────────────────────────────
// Contrat backend : docs/GOOGLE_AUTH_FLUTTER.md (repo Omnisms-backend)
//   GET  /api/auth/google                      → Google → retour avec ?code=…
//   POST /api/auth/google/exchange { code }    → { token, user }
//   POST /api/auth/google/contacts/authorize   → { authorizationUrl }
//   POST /api/contacts/google/import           → compteurs d'import
//
// Règles :
//   - Aucun token Google côté PWA : seul le JWT OmniSMS est stocké
//     (mêmes clés localStorage que le login email/mot de passe).
//   - Le backend gère People API, la normalisation, la déduplication et
//     l'association numéro → utilisateur OmniSMS.
//   - Les messages affichés sont des messages utilisateur : jamais de
//     stack trace, de token ni de détail OAuth.

const GOOGLE_LOGIN_URL = API_BASE + '/api/auth/google';
const GOOGLE_FLOW_KEY  = 'omnisms_google_flow';
const GOOGLE_DONE_KEY  = 'omnisms_google_contacts_done';

function googleAuthMessage(code) {
  switch (code) {
    case 'GOOGLE_OAUTH_DENIED':            return 'Connexion Google annulée.';
    case 'GOOGLE_NOT_CONFIGURED':          return 'La connexion Google n\'est pas encore disponible. Utilisez votre email et votre mot de passe.';
    case 'GOOGLE_EXCHANGE_CODE_INVALID':   return 'La session Google a expiré. Réessayez.';
    case 'GOOGLE_STATE_INVALID':           return 'Connexion Google interrompue. Réessayez.';
    case 'GOOGLE_IDENTITY_CONFLICT':       return 'Ce compte Google est déjà lié à un autre compte OmniSMS.';
    case 'GOOGLE_IDENTITY_INVALID':
    case 'GOOGLE_IDENTITY_MISSING':        return 'Compte Google non vérifié. Réessayez avec un autre compte.';
    case 'GOOGLE_EXCHANGE_FAILED':         return 'Impossible de finaliser la connexion Google. Réessayez.';
    case 'TIMEOUT':                        return 'Le serveur met trop de temps à répondre. Réessayez dans quelques instants.';
    case 'NETWORK':                        return 'Impossible de joindre le serveur. Vérifiez votre connexion, puis réessayez.';
    case 'GOOGLE_RETURN_MISSING':          return 'La connexion Google n\'a pas abouti : le navigateur n\'est pas revenu sur OmniSMS. Réessayez, ou connectez-vous avec votre email et votre mot de passe.';
    default:                               return 'Impossible de se connecter avec Google. Réessayez.';
  }
}

function googleContactsMessage(code) {
  switch (code) {
    case 'GOOGLE_OAUTH_DENIED':
    case 'GOOGLE_CONTACTS_PERMISSION_REQUIRED': return 'Autorisation Google refusée.';
    case 'GOOGLE_NOT_CONFIGURED':               return 'L\'import des contacts Google n\'est pas encore disponible.';
    case 'GOOGLE_CONTACTS_AUTH_REQUIRED':
    case 'GOOGLE_TOKEN_EXPIRED':
    case 'GOOGLE_REFRESH_TOKEN_MISSING':
    case 'GOOGLE_STATE_INVALID':
    case 'GOOGLE_CONTACTS_AUTH_FAILED':
    case 'GOOGLE_CONTACTS_ACCOUNT_MISMATCH':    return 'Autorisation Google requise. Réessayez.';
    case 'GOOGLE_PEOPLE_API_UNAVAILABLE':
    case 'GOOGLE_ENCRYPTION_NOT_CONFIGURED':    return 'Google Contacts est temporairement indisponible. Réessayez.';
    case 'NO_TOKEN':
    case 'INVALID_TOKEN':
    case 'INVALID_SESSION':
    case 'NO_SESSION':                          return 'Vous devez être connecté pour importer vos contacts Google.';
    case 'TIMEOUT':                             return 'Aucune réponse de Google. Réessayez.';
    case 'BROWSER_BLOCKED':                     return 'Autorisez les fenêtres pop-up pour OmniSMS, puis réessayez.';
    case 'GOOGLE_RETURN_MISSING':               return 'L\'autorisation Google n\'a pas abouti : le navigateur n\'est pas revenu sur OmniSMS. Réessayez.';
    default:                                    return 'Impossible d\'importer les contacts Google.';
  }
}

function googleImportSummary(d) {
  if (!d) return '';
  const n = k => Number(d[k] || 0);
  if (d.empty === true || (n('imported') === 0 && n('updated') === 0)) return 'aucun nouveau contact';
  const parts = [];
  if (n('imported'))       parts.push(`${n('imported')} importé${n('imported') > 1 ? 's' : ''}`);
  if (n('updated'))        parts.push(`${n('updated')} mis à jour`);
  if (n('omnismsMatches')) parts.push(`${n('omnismsMatches')} sur OmniSMS`);
  return parts.join(', ');
}

function _setGoogleBtnLoading(btnId, labelId, loading, label, defaultLabel) {
  const btn = document.getElementById(btnId);
  if (!btn) return;
  btn.disabled = !!loading;
  const lbl = document.getElementById(labelId);
  if (lbl) lbl.textContent = loading ? (label || 'Chargement…') : defaultLabel;
  const existing = btn.querySelector('.g-spinner');
  if (loading && !existing) {
    const sp = document.createElement('span');
    sp.className = 'g-spinner';
    btn.insertBefore(sp, btn.firstChild);
  } else if (!loading && existing) {
    existing.remove();
  }
}

function _setGoogleLoginLoading(loading, label) {
  _setGoogleBtnLoading('google-login-btn', 'google-login-label', loading, label, 'Continuer avec Google');
}

function _setGoogleImportLoading(loading, label) {
  _setGoogleBtnLoading('google-import-btn', 'google-import-label', loading, label, 'Importer depuis Google');
}

// ── 1. Connexion Google ──────────────────────────────────────────────────────
// Délai d'attente de l'échange : le backend tourne sur Render free tier
// (réveil possible jusqu'à ~50 s). Au-delà, on affiche une erreur explicite
// au lieu de laisser le bouton tourner indéfiniment.
const GOOGLE_EXCHANGE_TIMEOUT_MS = 75000;
// Délai effectif : raccourcissable uniquement pour les tests automatisés.
const _googleExchangeTimeout = () =>
  Number(window.__OMNISMS_GOOGLE_EXCHANGE_TIMEOUT_MS) || GOOGLE_EXCHANGE_TIMEOUT_MS;

// Anti-rejeu : le code d'échange est à usage unique côté backend (2 min).
// On ne renvoie jamais deux fois le même code, même si l'URL est rejouée.
let _consumedGoogleCode = null;

function startGoogleLogin() {
  if (State._googleBusy) return;                 // anti double-clic
  State._googleBusy = true;
  showError('login-error', '');
  _setGoogleLoginLoading(true, 'Connexion à Google…');
  try { sessionStorage.setItem(GOOGLE_FLOW_KEY, 'login'); } catch (_) {}

  // Redirection plein onglet : en PWA les schémas personnalisés
  // (omnisms://) ne fonctionnent pas dans un navigateur.
  window.location.href = GOOGLE_LOGIN_URL;
}

// Écran dédié au traitement du retour OAuth web (/auth/google/callback).
// Passe par le routeur existant (showScreen) : aucun second système d'écrans.
function _showGoogleCallbackScreen(step) {
  const el = document.getElementById('gcb-step');
  if (el && step) el.textContent = step;
  showScreen('screen-google-callback');
}

async function _finishGoogleLogin(code) {
  // Le code est à usage unique : un second passage avec le même code
  // (rechargement, bouton précédent, URL rejouée) est ignoré.
  if (!code || code === _consumedGoogleCode) return false;
  _consumedGoogleCode = code;

  // Retour navigateur : l'écran de connexion n'est plus visible, on affiche
  // donc un état de traitement explicite (le backend Render peut mettre
  // jusqu'à ~50 s à réveiller : jamais de splash sans indication).
  _showGoogleCallbackScreen('Connexion Google en cours…');
  _setGoogleLoginLoading(true, 'Connexion en cours…');

  let res = null;
  try {
    res = await API.post('/api/auth/google/exchange', { code },
                         { timeoutMs: _googleExchangeTimeout() });
  } catch (e) {
    res = { ok: false, status: 0, data: { code: 'NETWORK' } };
  }

  // Quoi qu'il arrive (succès, erreur, exception) : on sort de l'état
  // « chargement ». Sans cela, un incident laissait le spinner actif.
  State._googleBusy = false;
  _setGoogleLoginLoading(false);

  if (res && res.ok && res.data && res.data.token) {
    // Compte Google neuf (ou existant non vérifié) : le serveur décide.
    // Aucune session ni tableau de bord avant confirmation du numéro.
    if (otpBegin(res.data, 'google', true)) return true;

    // Même persistance que login() : un seul système de session.
    State.token = res.data.token;
    State.user  = res.data.user || {};
    localStorage.setItem('auth_token', State.token);
    localStorage.setItem('user_data', JSON.stringify(State.user));
    showError('login-error', '');
    try { sessionStorage.removeItem(GOOGLE_FLOW_KEY); } catch (_) {}

    initDashboard();

    // Comme login() : un compte Google sans numéro → onglet Paramètres
    if (State.user.needsPhone || !State.user.phone) {
      setTimeout(() => {
        switchTab('settings');
        showToast('Merci d\'ajouter votre numéro de téléphone dans Paramètres.');
      }, 800);
    }
    return true;
  }

  // Échec → retour explicite, jamais de spinner infini.
  const errCode = (res && res.data && res.data.code)
    || (res && res.timedOut ? 'TIMEOUT' : 'NETWORK');
  const message = googleAuthMessage(errCode);

  // Un utilisateur déjà connecté ne doit pas être projeté sur l'écran de
  // connexion : sa session est intacte, on reste sur l'application.
  if (State.token && State.user) {
    initDashboard();
    showToast(message, 6000);
    return false;
  }

  showScreen('screen-login');
  showError('login-error', message);
  return false;
}

// ── 2. Import Google Contacts ────────────────────────────────────────────────
async function importFromGoogle() {
  if (State._googleBusy) return;                 // anti double-clic
  if (!State.token) { showToast(googleContactsMessage('NO_SESSION')); return; }

  State._googleBusy = true;
  _setGoogleImportLoading(true, 'Connexion à Google…');

  // La fenêtre doit être ouverte PENDANT le geste utilisateur,
  // sinon elle est bloquée par le navigateur.
  let win = null;
  try { win = window.open('', 'omnisms_google_contacts'); } catch (_) { win = null; }

  const res = await API.post('/api/auth/google/contacts/authorize', {});
  const url = (res && res.ok && res.data) ? res.data.authorizationUrl : null;

  if (!url) {
    if (win) { try { win.close(); } catch (_) {} }
    State._googleBusy = false;
    _setGoogleImportLoading(false);
    showToast(googleContactsMessage(res && res.data ? res.data.code : 'NETWORK'), 5000);
    return;
  }

  try { sessionStorage.setItem(GOOGLE_FLOW_KEY, 'contacts'); } catch (_) {}
  try { localStorage.removeItem(GOOGLE_DONE_KEY); } catch (_) {}

  if (win) {
    State._googleWin = win;
    win.location.href = url;
    showToast('Autorisez OmniSMS dans le nouvel onglet…', 6000);
    _startGoogleContactsWatcher();
  } else {
    // Pop-up bloquée → même onglet (le retour relancera l'application)
    window.location.href = url;
  }
}

async function _runGoogleContactsImport() {
  _setGoogleImportLoading(true, 'Importation des contacts…');
  showToast('Importation des contacts…', 2500);

  const res = await API.post('/api/contacts/google/import', {});

  State._googleBusy = false;
  _setGoogleImportLoading(false);

  if (res.ok && res.data && res.data.success !== false) {
    // Rechargement complet depuis le backend : la déduplication est côté
    // serveur, on ne fusionne rien localement.
    await loadContacts();
    const detail = googleImportSummary(res.data);
    showToast(detail ? `Contacts importés : ${detail}` : 'Contacts importés', 5000);
    return { ok: true };
  }

  const code = (res && res.data) ? res.data.code : 'NETWORK';
  showToast(googleContactsMessage(code), 5000);
  return { ok: false, code };
}

// ── 3. Retour depuis Google (même onglet ou onglet de consentement) ──────────
function _detectGoogleCallback(params) {
  const path  = window.location.pathname || '';
  const code  = params.get('code');
  const error = params.get('error');
  const auth  = params.get('authorized');
  let flowHint = null;
  try { flowHint = sessionStorage.getItem(GOOGLE_FLOW_KEY); } catch (_) {}

  if (code) return { kind: 'login', code };
  if (auth === '1' || auth === 'true') return { kind: 'contacts', authorized: true };
  if (error) {
    const isContacts = path.includes('contacts') || flowHint === 'contacts';
    return { kind: isContacts ? 'contacts' : 'login', error };
  }
  return null;
}

function _cleanGoogleQuery() {
  try {
    const url = new URL(window.location.href);
    ['code', 'error', 'authorized', 'state', 'scope', 'iss'].forEach(k => url.searchParams.delete(k));
    const qs = url.searchParams.toString();
    window.history.replaceState({}, '', url.pathname + (qs ? '?' + qs : '') + url.hash);
  } catch (_) {}
}

/// Appelé au démarrage : retourne true si un callback Google a été traité.
async function handleGoogleCallback() {
  try {
    const params = new URLSearchParams(window.location.search);
    const cb = _detectGoogleCallback(params);
    if (!cb) return false;

    // Le code est à usage unique : nettoyer l'URL pour éviter tout rejeu.
    _cleanGoogleQuery();
    try { sessionStorage.removeItem(GOOGLE_FLOW_KEY); } catch (_) {}

    if (cb.kind === 'login') {
      if (cb.code) await _finishGoogleLogin(cb.code);
      else {
        State._googleBusy = false;
        _setGoogleLoginLoading(false);
        // Même écran de traitement que le chemin « code » : le refus est
        // affiché sur l'écran de connexion, jamais sur un écran de chargement.
        _showGoogleCallbackScreen('Connexion Google interrompue…');
        showScreen('screen-login');
        showError('login-error', googleAuthMessage(cb.error));
      }
      return true;
    }

    // ── Flux contacts ──
    _notifyGoogleContactsDone(cb);

    // Onglet de consentement (ouvert par window.open) : prévenir l'onglet
    // principal puis se fermer.
    if (window.opener && !window.opener.closed) {
      _renderGoogleCallbackTab(cb);
      return true;
    }

    // Retour dans le même onglet : reprendre l'app puis importer.
    if (State.token && State.user) {
      initDashboard();
      switchTab('contacts');
      if (cb.authorized) await _runGoogleContactsImport();
      else { State._googleBusy = false; showToast(googleContactsMessage(cb.error || 'GOOGLE_OAUTH_DENIED'), 5000); }
    } else {
      showScreen('screen-login');
      showToast(googleContactsMessage('NO_SESSION'), 5000);
    }
    return true;
  } catch (e) {
    console.warn('[Google] callback ignoré', e);
    return false;
  }
}

/// Appelé au démarrage, après handleGoogleCallback().
///
/// Couvre le cas où le flux Google a bien été lancé (l'onglet est parti vers
/// le backend) mais où le retour n'a jamais livré `?code=` / `?error=`
/// (retour interrompu, cible de redirection non ouvrable, bouton précédent…).
/// Sans cela l'utilisateur revenait sur un écran de connexion muet : ou, si
/// l'échange avait été lancé, sur un bouton bloqué en « chargement ».
/// Retourne true si un flux interrompu a été signalé.
function checkPendingGoogleFlow() {
  let flow = null;
  try { flow = sessionStorage.getItem(GOOGLE_FLOW_KEY); } catch (_) {}
  if (flow !== 'login' && flow !== 'contacts') return false;

  // Le flux est clos : nettoyer le drapeau et sortir de l'état « occupé ».
  try { sessionStorage.removeItem(GOOGLE_FLOW_KEY); } catch (_) {}
  State._googleBusy = false;
  _setGoogleLoginLoading(false);
  _setGoogleImportLoading(false);

  try {
    if (flow === 'login') {
      // Ne pas écraser un écran déjà authentifié.
      if (!(State.token && State.user)) {
        showScreen('screen-login');
        showError('login-error', googleAuthMessage('GOOGLE_RETURN_MISSING'));
      }
    } else {
      showToast(googleContactsMessage('GOOGLE_RETURN_MISSING'), 6000);
    }
  } catch (e) {
    console.warn('[Google] flux interrompu non signalé', e);
  }
  return true;
}

function _notifyGoogleContactsDone(cb) {
  const payload = {
    source: 'omnisms-google',
    kind: 'contacts',
    authorized: !!cb.authorized,
    error: cb.error || null,
  };
  try { localStorage.setItem(GOOGLE_DONE_KEY, JSON.stringify({ ...payload, at: Date.now() })); } catch (_) {}
  try {
    if (window.opener && !window.opener.closed) {
      window.opener.postMessage(payload, window.location.origin);
    }
  } catch (_) {}
}

function _renderGoogleCallbackTab(cb) {
  const ok = !!cb.authorized;
  document.body.innerHTML = `
    <div style="min-height:100dvh;display:flex;align-items:center;justify-content:center;
                background:#08090f;color:#e4eaf5;font-family:Inter,system-ui,sans-serif;
                text-align:center;padding:24px">
      <div>
        <div style="font-size:3rem;margin-bottom:12px;color:${ok ? '#4caf50' : '#ffb020'}">${ok ? omniIcon('check_circle') : omniIcon('warning')}</div>
        <h1 style="font-size:1.05rem;margin-bottom:8px">
          ${ok ? 'Autorisation Google enregistrée' : 'Autorisation Google annulée'}
        </h1>
        <p style="font-size:0.85rem;color:#6b7a96">
          ${ok ? 'Vos contacts sont en cours d\'import dans OmniSMS.' : 'Vous pouvez réessayer depuis OmniSMS.'}
          <br>Cet onglet va se fermer.
        </p>
      </div>
    </div>`;
  setTimeout(() => { try { window.close(); } catch (_) {} }, 1500);
}

// ── 4. Surveillance du retour (onglet principal) ─────────────────────────────
function _stopGoogleContactsWatcher() {
  if (State._googleWatcher) { clearInterval(State._googleWatcher); State._googleWatcher = null; }
  if (State._googleMsgHandler) {
    window.removeEventListener('message', State._googleMsgHandler);
    State._googleMsgHandler = null;
  }
}

function _startGoogleContactsWatcher() {
  _stopGoogleContactsWatcher();
  const startedAt = Date.now();
  const TIMEOUT_MS = 5 * 60 * 1000;

  // a) Message posté par l'onglet de consentement
  State._googleMsgHandler = (e) => {
    if (e.origin !== window.location.origin) return;
    const d = e.data;
    if (!d || d.source !== 'omnisms-google' || d.kind !== 'contacts') return;
    _onGoogleContactsResult(d);
  };
  window.addEventListener('message', State._googleMsgHandler);

  // b) Repli : flag écrit dans localStorage (+ événement storage)
  const onStorage = (e) => {
    if (e.key !== GOOGLE_DONE_KEY || !e.newValue) return;
    let flag = null;
    try { flag = JSON.parse(e.newValue); } catch (_) {}
    if (flag) _onGoogleContactsResult(flag);
  };
  window.addEventListener('storage', onStorage);
  State._googleStorageHandler = onStorage;

  // c) Repli final : polling + timeout
  State._googleWatcher = setInterval(() => {
    let flag = null;
    try { flag = JSON.parse(localStorage.getItem(GOOGLE_DONE_KEY) || 'null'); } catch (_) {}
    if (flag && Date.now() - (flag.at || 0) < 10 * 60 * 1000) {
      _onGoogleContactsResult(flag);
      return;
    }
    if (Date.now() - startedAt > TIMEOUT_MS) {
      _onGoogleContactsResult({ source: 'omnisms-google', kind: 'contacts', authorized: false, error: 'TIMEOUT' });
    }
  }, 700);
}

async function _onGoogleContactsResult(payload) {
  _stopGoogleContactsWatcher();
  if (State._googleStorageHandler) {
    window.removeEventListener('storage', State._googleStorageHandler);
    State._googleStorageHandler = null;
  }
  try { localStorage.removeItem(GOOGLE_DONE_KEY); } catch (_) {}
  if (State._googleWin) { try { State._googleWin.close(); } catch (_) {} State._googleWin = null; }
  try { sessionStorage.removeItem(GOOGLE_FLOW_KEY); } catch (_) {}

  if (!payload || !payload.authorized) {
    State._googleBusy = false;
    _setGoogleImportLoading(false);
    showToast(googleContactsMessage(payload && payload.error ? payload.error : 'GOOGLE_OAUTH_DENIED'), 5000);
    return;
  }

  await _runGoogleContactsImport();
}

// ─── GROUPES ──────────────────────────────────────────────────────────────────
async function loadGroups() {
  document.getElementById('groups-list').innerHTML =
    `<div class="loading-state"><div class="spinner"></div><p>Chargement...</p></div>`;

  const data = await API.get('/groups');
  State.groups = Array.isArray(data) ? data : (data?.groups || []);
  renderGroups();
}

function renderGroups() {
  const list = document.getElementById('groups-list');
  if (!list) return;

  if (State.groups.length === 0) {
    list.innerHTML = `
      <div class="empty-state">
        <div class="empty-icon">${omniIcon('group')}</div>
        <h3>Aucun groupe</h3>
        <p>Créez votre premier groupe.</p>
      </div>`;
    return;
  }

  const myId = State.user?.id || State.user?._id || '';
  list.innerHTML = State.groups.map(g => {
    const gid     = g.id || g._id;
    const name    = g.name || 'Groupe';
    const members = g.members?.length || g.memberCount || 0;
    const isOwner = g.ownerId === myId;
    const img     = g.image || g.icon || null;
    return `
      <div class="conv-item" onclick="openGroupConversation('${escHtml(gid)}', '${escHtml(name)}')">
        <div class="conv-avatar" style="background:linear-gradient(135deg,#1a3a6c,#0d2040)">
          ${img ? `<img src="${escHtml(img)}" style="width:100%;height:100%;border-radius:50%;object-fit:cover">` : '<span>' + omniIcon('group') + '</span>'}
        </div>
        <div class="conv-content">
          <div class="conv-header">
            <span class="conv-name">${escHtml(name)}</span>
            ${isOwner ? `<button class="btn-icon" style="font-size:0.85rem;opacity:0.7" onclick="event.stopPropagation();openEditGroupModal('${escHtml(gid)}','${escHtml(name)}','${escHtml(g.description||'')}','${escHtml(img||'')}')">${omniIcon('edit')}</button>` : ''}
          </div>
          <div class="conv-footer">
            <span class="conv-last-msg">${members} membre(s)${g.description ? ' \u00b7 ' + escHtml(g.description) : ''}</span>
            <span class="conv-channel-pill pill-omnisms" style="font-size:0.6rem">GROUPE</span>
          </div>
        </div>
      </div>`;
  }).join('');
}

function openEditGroupModal(gid, name, description, image) {
  // Remplir le modal d'édition
  const el = document.getElementById('edit-group-id');
  if (el) el.value = gid;
  const nameEl = document.getElementById('edit-group-name');
  if (nameEl) nameEl.value = name;
  const descEl = document.getElementById('edit-group-desc');
  if (descEl) descEl.value = description || '';
  const imgEl = document.getElementById('edit-group-image');
  if (imgEl) imgEl.value = image || '';
  // Réinitialiser la preview photo
  const preview = document.getElementById('edit-group-photo-preview');
  if (preview) {
    if (image && image.startsWith('http')) {
      preview.innerHTML = `<img src="${escHtml(image)}" style="width:100%;height:100%;object-fit:cover;border-radius:50%" alt="photo">`;
    } else {
      preview.innerHTML = omniIcon('group');
    }
  }
  // Réinitialiser le fichier sélectionné
  const photoInput = document.getElementById('edit-group-photo-input');
  if (photoInput) photoInput.value = '';
  // P4 FIX: Réinitialiser le champ d'ajout de membre
  const addInput = document.getElementById('edit-group-add-member-input');
  if (addInput) addInput.value = '';
  const addResult = document.getElementById('edit-group-add-member-result');
  if (addResult) addResult.textContent = '';
  openModal('modal-edit-group');
}

// P4 : Ajouter un membre au groupe depuis le modal d'édition
// Accepte : numéro de téléphone, @username, ou UID direct
async function addMemberFromEditModal() {
  const gid      = document.getElementById('edit-group-id')?.value;
  const input    = document.getElementById('edit-group-add-member-input');
  const resultEl = document.getElementById('edit-group-add-member-result');
  const btn      = document.getElementById('edit-group-add-member-btn');
  const identifier = input?.value?.trim();

  if (!gid || !identifier) {
    if (resultEl) { resultEl.style.color = 'var(--accent)'; resultEl.textContent = 'Saisissez un numéro, @username ou UID.'; }
    return;
  }

  if (btn) { btn.disabled = true; btn.textContent = '⏳'; }
  if (resultEl) { resultEl.style.color = 'var(--text-secondary)'; resultEl.textContent = 'Recherche…'; }

  try {
    // Appel backend : POST /groups/:id/members avec identifier générique
    // Le backend résout phone/username/UID via userResolver
    const res = await API.post(`/groups/${gid}/members`, { identifier });

    if (res.ok) {
      if (resultEl) { resultEl.style.color = '#4caf50'; resultEl.textContent = 'Membre ajouté avec succès.'; }
      if (input) input.value = '';
      // Rafraîchir la liste des groupes en arrière-plan
      loadGroups();
    } else {
      const errMsg = res.data?.error || res.data?.message || 'Erreur lors de l\'ajout.';
      if (resultEl) { resultEl.style.color = 'var(--accent)'; resultEl.textContent = errMsg; }
    }
  } catch(e) {
    if (resultEl) { resultEl.style.color = 'var(--accent)'; resultEl.textContent = 'Erreur réseau. Réessayez.'; }
  } finally {
    if (btn) { btn.disabled = false; btn.textContent = '+ Ajouter'; }
  }
}

function previewGroupPhoto(input) {
  const file = input?.files?.[0];
  if (!file) return;
  const preview = document.getElementById('edit-group-photo-preview');
  if (preview) {
    const reader = new FileReader();
    reader.onload = (e) => {
      preview.innerHTML = `<img src="${e.target.result}" style="width:100%;height:100%;object-fit:cover;border-radius:50%" alt="preview">`;
    };
    reader.readAsDataURL(file);
  }
}

async function saveGroupEdits() {
  const gid  = document.getElementById('edit-group-id')?.value;
  const name = document.getElementById('edit-group-name')?.value?.trim();
  const desc = document.getElementById('edit-group-desc')?.value?.trim();
  const img  = document.getElementById('edit-group-image')?.value?.trim();
  const photoFile = document.getElementById('edit-group-photo-input')?.files?.[0];

  if (!gid) return;

  // Si une photo a été sélectionnée, l'uploader en premier
  if (photoFile) {
    showToast('Compression et upload de la photo...');
    let uploadBlob;
    try { uploadBlob = await compressImageForAvatar(photoFile); } catch (_) { uploadBlob = photoFile; }
    const formData = new FormData();
    formData.append('image', uploadBlob, 'group.jpg');   // backend attend 'image'
    const uploadRes = await API.postForm(`/groups/${gid}/avatar`, formData);
    if (!uploadRes.ok) {
      showToast(uploadRes.data?.error || "Échec de l'upload de la photo");
      return;
    }
    // La photo est sauvegardée : continuer pour mettre à jour les autres champs
  }

  const body = {};
  if (name) body.name = name;
  if (desc !== undefined) body.description = desc;
  if (img)  body.image = img;

  // Mettre à jour le groupe si des champs texte ont changé
  if (Object.keys(body).length > 0) {
    const res = await API.put(`/groups/${gid}`, body);
    if (!res.ok) {
      showToast(res.data?.error || 'Erreur lors de la mise à jour');
      return;
    }
  }

  closeModal('modal-edit-group');
  showToast('Groupe mis à jour');
  loadGroups();
}

function openGroupConversation(groupId, groupName) {
  openConversation(groupId, groupId, groupName, true);
}

async function createGroup(name, description) {
  if (!name.trim()) { showToast('Nom du groupe requis'); return; }
  const checked = document.querySelectorAll('#group-member-list input[type=checkbox]:checked');
  const memberIds = Array.from(checked).map(c => c.value);
  if (memberIds.length === 0) { showToast('Sélectionnez au moins un membre'); return; }

  setLoading('create-group-btn', true, 'Créer');
  const res = await API.post('/groups', { name: name.trim(), description: description.trim(), members: memberIds });
  setLoading('create-group-btn', false, 'Créer');

  if (res.ok) {
    closeModal('modal-create-group');
    showToast('Groupe créé !');
    const group = res.data.group || res.data;
    const gid   = group?.id || group?._id;
    const gname = group?.name || name;
    await loadGroups();
    if (gid) openGroupConversation(gid, gname);
  } else {
    showToast(res.data.message || 'Erreur lors de la création');
  }
}

function openCreateGroupModal() {
  const registeredContacts = State.contacts.filter(c => c.userId || c.registeredUserId);
  const container = document.getElementById('group-member-list');
  if (container) {
    if (registeredContacts.length === 0) {
      container.innerHTML = '<p class="text-muted">Aucun contact enregistré sur OmniSMS</p>';
    } else {
      container.innerHTML = registeredContacts.map(c => {
        const uid  = c.userId || c.registeredUserId;
        const name = c.name || c.displayName || c.phone;
        return `<label class="member-checkbox"><input type="checkbox" value="${escHtml(uid)}"><span>${escHtml(name)}</span></label>`;
      }).join('');
    }
  }
  openModal('modal-create-group');
}

// ─── GROUPS MEMBER MANAGEMENT ────────────────────────────────────────────────
async function openGroupMembersModal(gid, gname) {
  // Try the dedicated /members endpoint first (returns enriched member data)
  let group = null;
  const membersRes = await API.get('/groups/' + gid + '/members');
  if (membersRes && membersRes.members) {
    // New endpoint: { id, name, ownerId, members: [{uid, name, avatar, isOwner}] }
    group = membersRes;
  } else {
    // Fallback to group list
    const listData = await API.get('/groups');
    const groups = Array.isArray(listData) ? listData : (listData?.groups || []);
    const found = groups.find(g => (g.id || g._id) === gid);
    if (found) {
      // Convert plain member UIDs to member objects
      group = {
        ...found,
        members: (found.members || []).map(uid => ({ uid, name: uid, isOwner: uid === found.ownerId })),
      };
    }
  }

  const myId    = State.user?.id || State.user?._id || '';
  const isOwner = group?.ownerId === myId;
  // Support both old (array of UIDs) and new (array of objects) member formats
  const rawMembers = group?.members || [];
  const members = rawMembers.map(m => {
    if (typeof m === 'string') return { uid: m, name: m, isOwner: m === group?.ownerId };
    return m;
  });

  // Build member list from contacts cache (for name enrichment fallback)
  const contactMap = {};
  State.contacts.forEach(c=>{ if(c.userId||c.registeredUserId) contactMap[c.userId||c.registeredUserId]={name:c.name||c.phone,phone:c.phone}; });

  let html = `<h4 style="margin-bottom:12px">Membres : ${escHtml(gname)}</h4>`;
  html += members.map(m => {
    const uid  = m.uid;
    const info = contactMap[uid] || {};
    // Prefer: member object name > contact cache name > truncated UID
    const displayName = uid === myId
      ? (State.user?.name || 'Moi')
      : (m.name && m.name !== uid ? m.name : (info.name || uid.slice(-8)));
    const isAdmin = m.isOwner || uid === group?.ownerId;
    const avatarHtml = m.avatar
      ? `<div class="member-avatar-sm" style="padding:0;overflow:hidden"><img src="${escHtml(m.avatar)}" style="width:100%;height:100%;object-fit:cover;border-radius:50%"></div>`
      : `<div class="member-avatar-sm">${getInitials(displayName)}</div>`;
    return `<div class="member-list-item">
      <div class="member-info">
        ${avatarHtml}
        <div><div class="member-name">${escHtml(displayName)}</div><div class="member-role">${isAdmin?'Admin':''}</div></div>
      </div>
      ${isOwner && uid !== myId ? `<div class="member-actions">
        <button class="btn-admin-transfer" onclick="transferAdmin('${escHtml(gid)}','${escHtml(uid)}','${escHtml(displayName)}')">Admin</button>
        <button class="btn-remove-member"  onclick="removeMember('${escHtml(gid)}','${escHtml(uid)}','${escHtml(displayName)}')">Retirer</button>
      </div>` : ''}
    </div>`;
  }).join('');

  if (isOwner) {
    // Add member section : members is now array of objects with uid field
    const memberUids = members.map(m => m.uid);
    const notInGroup = State.contacts.filter(c=>{
      const cuid=c.userId||c.registeredUserId; return cuid && !memberUids.includes(cuid);
    });
    if (notInGroup.length > 0) {
      html += `<hr style="margin:12px 0;border-color:var(--border)"><h5 style="margin-bottom:8px">Ajouter un membre</h5>`;
      html += notInGroup.map(c=>{
        const cuid=c.userId||c.registeredUserId;
        const nm=c.name||c.phone;
        return `<div class="member-list-item">
          <div class="member-info"><div class="member-avatar-sm">${getInitials(nm)}</div><div class="member-name">${escHtml(nm)}</div></div>
          <button class="btn-admin-transfer" onclick="addMember('${escHtml(gid)}','${escHtml(cuid)}','${escHtml(nm)}')">+ Ajouter</button>
        </div>`;
      }).join('');
    }
  }

  const modal = document.getElementById('modal-group-members');
  if (modal) {
    const body = modal.querySelector('.modal-body') || modal;
    body.innerHTML = html;
    openModal('modal-group-members');
  } else {
    // Fallback: use edit group modal
    const el = document.getElementById('edit-group-id');
    if (el) {
      const content2 = document.getElementById('modal-edit-group');
      if (content2) content2.querySelector('.modal-body').innerHTML = html;
    }
    showToast('Membres: ' + members.length + ' | ' + gname);
  }
}

async function addMember(gid, uid, name) {
  const res = await API.post('/groups/'+gid+'/members', { members:[uid] });
  if (res.ok) { showToast(name+' ajouté(e)'); loadGroups(); closeModal('modal-group-members'); }
  else         showToast(res.data?.error||'Erreur ajout membre');
}

async function removeMember(gid, uid, name) {
  if (!confirm('Retirer '+name+' du groupe ?')) return;
  const res = await API.delete('/groups/'+gid+'/members/'+uid);
  if (res.ok) { showToast(name+' retiré(e)'); loadGroups(); closeModal('modal-group-members'); }
  else         showToast(res.data?.error||'Erreur suppression membre');
}

async function transferAdmin(gid, uid, name) {
  if (!confirm('Transférer l\'admin à '+name+' ?')) return;
  const res = await API.put('/groups/'+gid+'/admin', { newOwner: uid });
  if (res.ok) { showToast('Admin transféré à '+name); loadGroups(); closeModal('modal-group-members'); }
  else         showToast(res.data?.error||'Erreur transfert admin');
}

// ─── PARAMÈTRES ───────────────────────────────────────────────────────────────
// ── PAGE PUBLIQUE « POLITIQUE DE CONFIDENTIALITÉ » (/privacy) ───────────────
// Accessible sans compte et sans session, depuis la PWA comme depuis
// l'application. Le routage : l'URL /privacy est servie par la réécriture
// Vercel (voir vercel.json) puis détectée au démarrage (voir plus bas).
function openPrivacy() {
  const el = document.getElementById('privacy-content');
  if (window.OmniSmsPrivacy) window.OmniSmsPrivacy.render(el, 'fr');
  showScreen('screen-privacy');
  // Ouverte depuis l'app : on reflète la route dans l'URL (sans recharger).
  if (window.OmniSmsPrivacy && !window.OmniSmsPrivacy.isRoute()) {
    try { history.pushState({}, '', '/privacy'); } catch (_) {}
  }
  window.scrollTo(0, 0);
  const scroller = document.querySelector('#screen-privacy .privacy-scroll');
  if (scroller) scroller.scrollTop = 0;
}

function closePrivacy() {
  // Arrivé directement sur /privacy : retour à l'accueil de la PWA plutôt
  // qu'à un historique inexistant.
  if (window.OmniSmsPrivacy && window.OmniSmsPrivacy.isRoute() && history.length <= 1) {
    location.assign('/');
    return;
  }
  history.back();
}

// ── PAGE PUBLIQUE « CONDITIONS GÉNÉRALES D'UTILISATION » (/terms) ────────────
// Même mécanisme que /privacy : l'URL est servie par la réécriture Vercel /
// Firebase Hosting (voir vercel.json et firebase.json), le contenu vit dans
// public/terms.js et la page reste accessible sans compte ni session.
function openTerms() {
  const el = document.getElementById('terms-content');
  if (window.OmniSmsTerms) window.OmniSmsTerms.render(el, 'fr');
  showScreen('screen-terms');
  if (window.OmniSmsTerms && !window.OmniSmsTerms.isRoute()) {
    try { history.pushState({}, '', '/terms'); } catch (_) {}
  }
  window.scrollTo(0, 0);
  const scroller = document.querySelector('#screen-terms .privacy-scroll');
  if (scroller) scroller.scrollTop = 0;
}

function closeTerms() {
  if (window.OmniSmsTerms && window.OmniSmsTerms.isRoute() && history.length <= 1) {
    location.assign('/');
    return;
  }
  history.back();
}

function renderSettings() {
  const name     = State.user?.name     || '';
  const email    = State.user?.email    || '';
  const phone    = State.user?.phone    || '';
  const username = State.user?.username || '';
  const avatar   = State.user?.avatar   || null;
  const isPremium= State.user?.isSubscribed || State.user?.premium || false;

  const el = document.getElementById('settings-content');
  if (!el) return;

  el.innerHTML = `
    <div class="settings-card">
      <div class="settings-avatar-wrapper" onclick="document.getElementById('avatar-upload-input').click()" title="Changer la photo">
        ${avatar
          ? `<img src="${escHtml(avatar)}" class="settings-avatar-img" alt="Photo de profil">`
          : `<div class="settings-avatar">${getInitials(name || email)}</div>`
        }
        <div class="settings-avatar-overlay">${omniIcon('photo_camera')}</div>
      </div>
      <input id="avatar-upload-input" type="file" accept="image/*" style="display:none"
             onchange="uploadAvatar(this.files[0])">
      <h3>${escHtml(name || email)}</h3>
      ${username ? `<p class="text-muted">@${escHtml(username)}</p>` : ''}
      ${phone ? `<p class="text-muted">${escHtml(phone)}</p>` : '<p style="color:var(--warning);font-size:0.8rem;display:flex;align-items:center;gap:6px;justify-content:center">' + omniIcon('warning') + ' Téléphone non renseigné</p>'}
      ${isPremium ? `<span style="display:inline-flex;align-items:center;gap:5px;background:linear-gradient(135deg,rgba(0,200,255,0.15),rgba(0,87,255,0.2));border:1px solid var(--accent-soft);border-radius:var(--radius-full);padding:4px 14px;font-size:0.78rem;font-weight:700;color:var(--accent);margin-top:4px">${omniIcon('verified')} Premium actif</span>` : ''}
    </div>

    <div class="settings-section">
      <h4>Modifier le profil</h4>
      <div class="form-group">
        <label class="form-label">Nom</label>
        <input id="settings-name" type="text" class="form-input" value="${escHtml(name)}" placeholder="Votre nom">
      </div>
      <div class="form-group">
        <label class="form-label">Nom d'utilisateur</label>
        <input id="settings-username" type="text" class="form-input" value="${escHtml(username)}" placeholder="@monpseudo">
      </div>
      <div class="form-group">
        <label class="form-label">T\u00e9l\u00e9phone <span style="color:var(--accent)">*</span></label>
        <input id="settings-phone" type="tel" class="form-input" value="${escHtml(phone)}" placeholder="+22670123456">
      </div>
      <div class="form-group">
        <label class="form-label">Email</label>
        <input id="settings-email" type="email" class="form-input" value="${escHtml(email)}" placeholder="votre@email.com">
      </div>
      <div class="form-group">
        <label class="form-label">Nouveau mot de passe</label>
        <input id="settings-password" type="password" class="form-input" placeholder="\u2022\u2022\u2022\u2022\u2022\u2022\u2022\u2022 (laisser vide pour ne pas changer)" minlength="8">
      </div>
      <button class="btn-primary" style="width:100%;margin-top:12px" onclick="saveProfile()">
        ${omniIcon('check_circle')} Mettre à jour
      </button>
    </div>

    <div class="settings-section">
      <h4>Abonnement</h4>
      <div class="subscribe-banner" onclick="openSubscriptionPage()" id="subscribe-banner"
           role="button" tabindex="0" aria-label="Voir l'abonnement Premium"
           onkeydown="if((event.key==='Enter'||event.key===' ')&&event.target===this){event.preventDefault();openSubscriptionPage();}">
        <div class="subscribe-banner-icon">${omniIcon('workspace_premium')}</div>
        <div class="subscribe-banner-text">
          <div class="subscribe-banner-title">Passer \u00e0 Premium</div>
          <div class="subscribe-banner-sub">SMS illimit\u00e9s, vocaux, transcriptions</div>
        </div>
        <button class="btn-subscribe" onclick="event.stopPropagation();handleSubscription()">S'abonner</button>
      </div>
    </div>

    <div class="settings-section">
      <h4>Compte</h4>
      <button class="btn-ghost" style="width:100%;margin-bottom:10px;justify-content:flex-start;gap:10px" onclick="logout()">
        ${omniIcon('logout')} Se déconnecter
      </button>
      <button class="btn-ghost" style="width:100%;color:var(--error);border-color:rgba(255,69,101,0.3);justify-content:flex-start;gap:10px" onclick="deleteAccount()">
        ${omniIcon('delete')} Supprimer mon compte
      </button>
    </div>
    <div class="settings-section">
      <h4>Informations légales</h4>
      <a class="btn-ghost" style="width:100%;justify-content:flex-start;gap:10px;text-decoration:none" href="/privacy-policy" target="_blank" rel="noopener">
        ${omniIcon('lock')} Politique de confidentialité
      </a>
      <button class="btn-ghost" style="width:100%;justify-content:flex-start;gap:10px;margin-top:8px" onclick="openTerms()">
        ${omniIcon('description')} Conditions générales d'utilisation
      </button>
    </div>
    <div class="settings-section">
      <h4>Application</h4>
      <div class="settings-row">
        <span>Version</span>
        <span class="text-muted">5.0.0</span>
      </div>
    </div>`;

  loadPremiumStatus(State.user?.id || State.user?._id);
}

async function saveProfile() {
  const name     = document.getElementById('settings-name')?.value?.trim();
  const email    = document.getElementById('settings-email')?.value?.trim();
  const phone    = document.getElementById('settings-phone')?.value?.trim();
  const password = document.getElementById('settings-password')?.value;
  const username = document.getElementById('settings-username')?.value?.trim();

  const body = {};
  if (name)     body.name     = name;
  if (email)    body.email    = email;
  if (phone)    body.phone    = phone;
  if (username) body.username = username;
  if (password && password.length >= 8) body.password = password;

  if (Object.keys(body).length === 0) { showToast('Aucune modification'); return; }

  const saveBtn = document.querySelector('[onclick="saveProfile()"]');
  if (saveBtn) { saveBtn.disabled = true; saveBtn.textContent = 'Mise à jour...'; }

  const res = await API.put('/api/me/profile', body);

  if (saveBtn) { saveBtn.disabled = false; saveBtn.textContent = 'Mettre à jour'; }

  if (res.ok) {
    // Si le backend renvoie l'utilisateur mis à jour, l'utiliser directement
    if (res.data?.user) {
      State.user = { ...(State.user || {}), ...res.data.user };
    } else {
      // Fallback: mettre à jour le state local immédiatement
      if (name)     State.user.name     = name;
      if (email)    State.user.email    = email;
      if (phone)    State.user.phone    = phone;
      if (username) State.user.username = username;
    }
    localStorage.setItem('user_data', JSON.stringify(State.user));
    renderUserInfo();
    renderSettings();
    showToast('Profil mis à jour');
    // Rafraîchir depuis le serveur pour confirmer la persistance
    await refreshUserProfile();
  } else {
    const errCode = res.data?.code;
    if (errCode === 'USERNAME_EXISTS') {
      showToast(`Nom d'utilisateur déjà utilisé : choisissez-en un autre`);
    } else if (errCode === 'INVALID_USERNAME') {
      showToast('Nom d\'utilisateur invalide (lettres, chiffres, _ . - seulement)');
    } else {
      showToast(res.data?.error || 'Erreur lors de la sauvegarde');
    }
  }
}

async function deleteAccount() {
  const confirmed = confirm(
    'Supprimer définitivement votre compte ?\n\n' +
    'Cette action est irréversible. Votre compte sera désactivé et vos données anonymisées.\n\n' +
    'Cliquez OK pour confirmer la suppression.'
  );
  if (!confirmed) return;

  // Double confirmation
  const confirmed2 = confirm('Êtes-vous absolument sûr(e) ? Cette action ne peut pas être annulée.');
  if (!confirmed2) return;

  const res = await API.delete('/api/me');
  if (res.ok) {
    showToast('Compte supprimé. Au revoir !');
    setTimeout(() => logout(), 1500);
  } else {
    showToast(res.data?.error || 'Erreur lors de la suppression du compte');
  }
}

/**
 * Compresse une image via canvas (max 400×400, JPEG 0.75).
 * Retourne un Blob JPEG compressé.
 */
function compressImageForAvatar(file) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    const url = URL.createObjectURL(file);
    img.onload = () => {
      URL.revokeObjectURL(url);
      const MAX = 400;
      let w = img.naturalWidth, h = img.naturalHeight;
      if (w > MAX || h > MAX) {
        if (w > h) { h = Math.round(h * MAX / w); w = MAX; }
        else       { w = Math.round(w * MAX / h); h = MAX; }
      }
      const canvas = document.createElement('canvas');
      canvas.width = w; canvas.height = h;
      canvas.getContext('2d').drawImage(img, 0, 0, w, h);
      canvas.toBlob(blob => {
        if (blob) resolve(blob);
        else      reject(new Error('Compression échouée'));
      }, 'image/jpeg', 0.75);
    };
    img.onerror = () => { URL.revokeObjectURL(url); reject(new Error('Lecture image impossible')); };
    img.src = url;
  });
}

async function uploadAvatar(file) {
  if (!file) return;
  showToast('Compression et upload de la photo...');

  let uploadBlob;
  try {
    uploadBlob = await compressImageForAvatar(file);
  } catch (_) {
    uploadBlob = file; // Fallback: envoyer original si compression échoue
  }

  const formData = new FormData();
  formData.append('avatar', uploadBlob, 'avatar.jpg');
  const res = await API.postForm('/api/me/avatar', formData);
  if (res.ok && res.data.avatarUrl) {
    State.user.avatar = res.data.avatarUrl;
    localStorage.setItem('user_data', JSON.stringify(State.user));
    renderUserInfo();
    renderSettings();
    showToast('Photo de profil mise à jour');
    // Resynchroniser depuis le serveur pour confirmer la persistance
    await refreshUserProfile();
  } else {
    showToast(res.data?.error || 'Échec de l\'upload');
  }
}

async function loadPremiumStatus(userId) {
  if (!userId) return;
  const data = await API.get(`/api/payment/user-status?userId=${userId}`);
  if (data?.isSubscribed || data?.premium) {
    const banner = document.getElementById('subscribe-banner');
    if (banner) {
      banner.innerHTML = `
        <div class="subscribe-banner-icon">${omniIcon('workspace_premium')}</div>
        <div class="subscribe-banner-text">
          <div class="subscribe-banner-title">Abonnement Premium</div>
          <div class="subscribe-banner-sub" style="color:var(--accent)">ACTIF</div>
        </div>`;
      banner.dataset.actif = '1';
    }
  }
}

// ─── PRÉSENTATION DE L'ABONNEMENT ────────────────────────────────────────────
// Affichée depuis la section « Abonnement » du profil, dans la modale Premium
// existante. Le paiement reste entièrement assuré par handleSubscription().
function openSubscriptionPage() {
  const body = document.getElementById('modal-payment-body');
  if (!body) return;
  const actif = !!(State.user?.isSubscribed || State.user?.premium
    || document.getElementById('subscribe-banner')?.dataset.actif);
  body.innerHTML = `
    <p><strong>Statut de votre compte :</strong> ${actif ? 'Premium actif' : 'Compte gratuit'}</p>
    <p style="margin:10px 0 16px;color:var(--text-secondary)">OmniSMS Premium : SMS illimités, vocaux, transcriptions.</p>
    ${actif ? '' : `<button class="btn-primary" style="width:100%" onclick="closeModal('modal-payment');handleSubscription()">S'abonner</button>`}`;
  openModal('modal-payment');
}

async function handleSubscription() {
  const userId = State.user?.id || State.user?._id;
  if (!userId) { showToast('Connectez-vous pour accéder au paiement'); return; }

  showToast('Redirection vers le paiement...');
  const res = await API.post('/api/payment/leekpay', {
    userId,
    email   : State.user?.email  || undefined,
    name    : State.user?.name   || undefined,
    phone   : State.user?.phone  || undefined,
    amount  : 2000,
    currency: 'XOF',
  });

  if (res.ok) {
    // data.payment_url est le champ officiel LeekPay
    // checkout_url / checkoutUrl sont des alias de compatibilité
    const url = res.data?.payment_url
             || res.data?.checkout_url
             || res.data?.checkoutUrl
             || res.data?.paymentUrl;
    const checkoutId = res.data?.checkout_id || res.data?.checkoutId;

    if (url) {
      // Stocker checkoutId pour le polling de retour
      if (checkoutId) localStorage.setItem('leekpay_pending', JSON.stringify({ checkoutId, userId, ts: Date.now() }));
      window.open(url, '_blank') || (window.location.href = url);
      // Lancer le polling : si le webhook n'est pas reçu, on poll manuellement
      if (checkoutId) startLeekPayPolling(checkoutId, userId);
    } else {
      showToast('URL de paiement manquante : contactez le support');
    }
  } else {
    if (res.data?.code === 'ALREADY_SUBSCRIBED') {
      showToast('Vous êtes déjà abonné OmniSMS Premium');
    } else if (res.data?.code === 'LEEKPAY_NOT_CONFIGURED') {
      showToast('Service de paiement temporairement indisponible');
    } else {
      showToast(res.data?.error || res.data?.message || 'Erreur lors du paiement');
    }
  }
}

// ─── LEEKPAY POLLING ─────────────────────────────────────────────────────────
// Polling officiel GET /api/v1/checkout/:id jusqu'à status = "paid"
// Utilisé en fallback si le webhook n'est pas reçu dans les 30s
function startLeekPayPolling(checkoutId, userId, maxAttempts = 15) {
  let attempts = 0;
  showToast('Paiement en attente : ne fermez pas la page...');

  const poll = async () => {
    attempts++;
    if (attempts > maxAttempts) {
      showToast('Délai expiré : si vous avez payé, votre compte sera activé sous 24h.');
      localStorage.removeItem('leekpay_pending');
      return;
    }

    try {
      const res = await API.post(`/api/payment/poll/${encodeURIComponent(checkoutId)}`, { userId });
      if (res.ok) {
        if (res.data?.isPaid || res.data?.status === 'paid') {
          localStorage.removeItem('leekpay_pending');
          showToast('Paiement confirmé : abonnement Premium activé.', 6000);
          // Rafraîchir le profil utilisateur
          if (State.user) { State.user.isSubscribed = true; State.user.premium = true; }
          localStorage.setItem('user_data', JSON.stringify(State.user));
          renderSettings();
          return;
        }
        if (['failed', 'cancelled', 'expired'].includes(res.data?.status)) {
          localStorage.removeItem('leekpay_pending');
          showToast('Paiement annulé ou échoué.');
          return;
        }
      }
    } catch (_) {}

    // Continuer le polling
    setTimeout(poll, 10000);  // toutes les 10s
  };

  setTimeout(poll, 15000);  // premier check après 15s
}

// Reprendre un polling en cours au chargement de la page (retour du paiement)
(function resumeLeekPayPolling() {
  try {
    const pending = JSON.parse(localStorage.getItem('leekpay_pending') || 'null');
    if (!pending) return;
    const age = Date.now() - (pending.ts || 0);
    // Ignorer si plus de 30 minutes
    if (age > 30 * 60 * 1000) { localStorage.removeItem('leekpay_pending'); return; }
    // Reprendre le polling
    setTimeout(() => startLeekPayPolling(pending.checkoutId, pending.userId, 10), 3000);
  } catch (_) {
    localStorage.removeItem('leekpay_pending');
  }
})();

// ─── MODALS ───────────────────────────────────────────────────────────────────
function openModal(id)  {
  const m = document.getElementById(id);
  if (m) { m.style.display = 'flex'; m.classList.add('active'); }
}
function closeModal(id) {
  const m = document.getElementById(id);
  if (m) { m.style.display = 'none'; m.classList.remove('active'); }
}

document.addEventListener('click', e => {
  if (e.target.classList.contains('modal')) closeModal(e.target.id);
});

// ─── UTILS ────────────────────────────────────────────────────────────────────
function escHtml(s) {
  if (s == null) return '';
  return String(s)
    .replace(/&/g,'&amp;')
    .replace(/</g,'&lt;')
    .replace(/>/g,'&gt;')
    .replace(/"/g,'&quot;')
    .replace(/'/g,'&#39;');
}

function getInitials(name) {
  if (!name) return '?';
  const parts = String(name).trim().split(/\s+/);
  if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase();
  return String(name)[0].toUpperCase();
}

function formatTime(ts) {
  if (!ts) return '';
  const d = new Date(ts);
  if (isNaN(d)) return '';
  return d.toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });
}

function formatRelativeTime(ts) {
  if (!ts) return '';
  let d;
  // Handle Firestore Timestamp objects
  if (ts && typeof ts === 'object' && ts._seconds) {
    d = new Date(ts._seconds * 1000);
  } else {
    d = new Date(ts);
  }
  if (isNaN(d)) return '';
  const now  = new Date();
  const diff = now - d;
  const sameDay = d.toDateString() === now.toDateString();
  if (sameDay) {
    return d.toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });
  }
  if (diff < 7 * 24 * 3600 * 1000) {
    const days = ['Dim','Lun','Mar','Mer','Jeu','Ven','Sam'];
    return days[d.getDay()];
  }
  return d.toLocaleDateString('fr-FR', { day: '2-digit', month: '2-digit' });
}

function showError(id, msg) {
  const el = document.getElementById(id);
  if (el) { el.textContent = msg; el.style.display = msg ? 'block' : 'none'; }
}

function setLoading(btnId, loading, label) {
  const btn = document.getElementById(btnId);
  if (!btn) return;
  btn.disabled    = loading;
  btn.textContent = loading ? 'Chargement...' : label;
}

function showToast(msg, duration = 3000) {
  const t = document.getElementById('toast');
  if (!t) return;
  t.textContent   = msg;
  t.style.opacity = '1';
  t.style.display = 'block';
  clearTimeout(t._timer);
  t._timer = setTimeout(() => { t.style.opacity = '0'; setTimeout(() => t.style.display = 'none', 300); }, duration);
}

// ─── INSTALL / DISTRIBUTION ───────────────────────────────────────────────────
// URL de l'APK Android : laisser vide jusqu'à ce que l'APK soit disponible
// Pour activer le téléchargement : renseigner l'URL publique du fichier .apk
// Exemple : const ANDROID_APK_URL = 'https://example.com/omnisms.apk';
const ANDROID_APK_URL = '';

// Capture de l'événement Chrome/Android "beforeinstallprompt" (PWA native install)
// Permet de déclencher la bannière native d'installation depuis le bouton OmniSMS
let _pwaInstallPrompt = null;
window.addEventListener('beforeinstallprompt', (e) => {
  // Empêche Chrome d'afficher la bannière automatiquement
  e.preventDefault();
  _pwaInstallPrompt = e;
  // Rendre le bouton install encore plus visible quand l'install native est disponible
  const btn = document.getElementById('topbar-install-btn');
  if (btn) btn.classList.add('install-btn--ready');
});

// Écoute la confirmation d'installation (app installée avec succès)
window.addEventListener('appinstalled', () => {
  _pwaInstallPrompt = null;
  const btn = document.getElementById('topbar-install-btn');
  if (btn) btn.classList.remove('install-btn--ready');
  showToast('OmniSMS installé avec succès');
});

// ─── Détection de la plateforme (lecture seule, ne bloque jamais l'utilisateur)
function _detectPlatform() {
  const ua = navigator.userAgent || '';
  const isIOS = /iPad|iPhone|iPod/.test(ua) && !window.MSStream;
  const isAndroid = /Android/.test(ua);
  const isStandalone =
    window.navigator.standalone === true ||
    window.matchMedia('(display-mode: standalone)').matches;
  return { isIOS, isAndroid, isStandalone };
}

function openInstallModal() {
  const { isIOS, isAndroid } = _detectPlatform();

  // Mettre en avant l'option pertinente selon la plateforme détectée
  // Les deux options restent toujours accessibles
  if (isIOS) {
    // Sur iPhone/iPad → ouvrir directement les instructions iOS
    showInstallView('ios');
  } else if (isAndroid && _pwaInstallPrompt) {
    // Sur Android Chrome avec prompt natif disponible → déclencher l'install native
    _pwaInstallPrompt.prompt();
    _pwaInstallPrompt.userChoice.then(() => { _pwaInstallPrompt = null; });
    return;
  } else {
    // Sinon (desktop, Android sans prompt, etc.) → vue de choix principale
    showInstallView('main');
  }

  openModal('modal-install');
}

function showInstallView(view) {
  const views = ['main', 'ios', 'android'];
  views.forEach(v => {
    const el = document.getElementById('install-view-' + v);
    if (el) el.style.display = v === view ? 'block' : 'none';
  });

  if (view === 'android') {
    _renderAndroidInstallContent();
  }
}

function _renderAndroidInstallContent() {
  const el = document.getElementById('android-install-content');
  if (!el) return;

  // Cas 1 : prompt natif PWA Chrome/Android disponible
  if (_pwaInstallPrompt) {
    el.innerHTML = `
      <p style="font-size:0.85rem;color:var(--text-secondary);margin-bottom:16px">
        Installez OmniSMS directement sur votre appareil Android.
      </p>
      <button class="btn-primary"
              style="display:flex;align-items:center;justify-content:center;gap:10px;width:100%"
              onclick="
                _pwaInstallPrompt && _pwaInstallPrompt.prompt();
                if(_pwaInstallPrompt) _pwaInstallPrompt.userChoice.then(()=>{_pwaInstallPrompt=null;});
                closeModal('modal-install');
              ">
        ${omniIcon('install_mobile')} Installer OmniSMS (PWA)
      </button>
      <p style="font-size:0.75rem;color:var(--text-muted);margin-top:16px;text-align:center">
        Ou téléchargez l'APK si vous préférez une application native.
      </p>
      ${ANDROID_APK_URL ? `
      <a href="${escHtml(ANDROID_APK_URL)}" download
         class="btn-ghost"
         style="display:flex;align-items:center;justify-content:center;gap:8px;text-decoration:none;margin-top:8px"
         onclick="closeModal('modal-install')">
        ${omniIcon('cloud_download')} Télécharger l'APK
      </a>` : ''}
    `;
    return;
  }

  if (ANDROID_APK_URL && ANDROID_APK_URL.trim() !== '') {
    // Cas 2 : APK disponible → bouton de téléchargement direct
    el.innerHTML = `
      <p style="font-size:0.85rem;color:var(--text-secondary);margin-bottom:16px">
        L'application Android OmniSMS est prête au téléchargement.
      </p>
      <div style="background:rgba(255,176,32,0.08);border:1px solid rgba(255,176,32,0.2);border-radius:var(--radius-sm);padding:12px 14px;font-size:0.78rem;color:var(--warning);margin-bottom:16px">
        ${omniIcon('warning')} Vous devrez peut-être <strong>autoriser l'installation depuis des sources inconnues</strong>
        dans les paramètres Android (Paramètres → Sécurité → Sources inconnues).
      </div>
      <a href="${escHtml(ANDROID_APK_URL)}" download
         class="btn-primary"
         style="display:flex;align-items:center;justify-content:center;gap:10px;text-decoration:none"
         onclick="closeModal('modal-install')">
        ${omniIcon('phone_android')} Télécharger l'APK Android
      </a>
    `;
  } else {
    // Cas 3 : APK pas encore disponible : "coming soon"
    el.innerHTML = `
      <div style="text-align:center;padding:24px 8px">
        <div style="font-size:3rem;margin-bottom:16px;color:#ffb020">${omniIcon('construction')}</div>
        <h3 style="font-size:1rem;font-weight:700;color:var(--text-primary);margin-bottom:8px">
          Application Android bientôt disponible
        </h3>
        <p style="font-size:0.85rem;color:var(--text-secondary);line-height:1.6;margin-bottom:16px">
          L'application Android OmniSMS est en cours de préparation.<br>
          En attendant, vous pouvez utiliser OmniSMS via votre navigateur.
        </p>
        <div class="coming-soon-badge">
          ⏳ Disponible prochainement
        </div>
        <p style="font-size:0.75rem;color:var(--text-muted);margin-top:20px">
          Sur Android Chrome, ajoutez OmniSMS à l'écran d'accueil :<br>
          Menu ⋮ → <strong>Ajouter à l'écran d'accueil</strong>
        </p>
      </div>
    `;
  }
}

// ─── VCF GUIDE MODAL ─────────────────────────────────────────────────────────
function openVcfGuideModal() {
  // Détection plateforme pour pré-sélectionner la bonne vue (comme install modal)
  const { isIOS, isAndroid } = _detectPlatform();
  if (isIOS) {
    showVcfView('ios');
  } else if (isAndroid) {
    showVcfView('android');
  } else {
    showVcfView('main');
  }
  openModal('modal-vcf-guide');
}

function showVcfView(view) {
  const views = ['main', 'ios', 'android'];
  views.forEach(v => {
    const el = document.getElementById('vcf-view-' + v);
    if (el) el.style.display = v === view ? 'block' : 'none';
  });
}

// ─── INIT ─────────────────────────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', async () => {
  if ('serviceWorker' in navigator) {
    navigator.serviceWorker.register('/sw.js').catch(() => {});
  }

  // État de service : la page publique /api/status du backend peut demander la
  // maintenance. Le contenu et la décision viennent du serveur ; en cas d'échec
  // réseau ou de route absente (404), la PWA s'ouvre normalement : l'incident
  // d'une route d'état ne doit jamais bloquer le service.
  if (window.OmniSmsMaintenance) {
    const enMaintenance = await window.OmniSmsMaintenance.verifierAuDemarrage();
    if (enMaintenance) return;
  }

  // Retour OAuth Google (?code=… / ?authorized=1 / ?error=…) : traité avant le
  // routage classique. Retourne false si l'URL ne contient rien de Google.
  if (await handleGoogleCallback()) return;

  // Aucun retour Google dans l'URL, mais un flux avait été lancé dans cet
  // onglet → le signaler explicitement au lieu d'un écran muet / d'un spinner.
  checkPendingGoogleFlow();

  // Routes publiques /privacy et /terms : traitées avant toute logique
  // d'authentification, pour rester accessibles sans compte (exigence :
  // pages légales publiques).
  if (window.OmniSmsPrivacy && window.OmniSmsPrivacy.isRoute()) {
    openPrivacy();
    return;
  }
  if (window.OmniSmsTerms && window.OmniSmsTerms.isRoute()) {
    openTerms();
    return;
  }

  // Vérification OTP laissée en suspens (onglet fermé, rechargement,
  // perte réseau) : on la reprend AVANT d'ouvrir le tableau de bord.
  if (!State.token && otpFlow.restore()) {
    showScreen('screen-otp');
    return;
  }

  if (State.token && State.user) {
    initDashboard();
  } else {
    showScreen('screen-login');
  }

  setTimeout(() => {
    if (document.getElementById('screen-splash')?.classList.contains('active')) {
      showScreen(State.token && State.user ? 'screen-dashboard' : 'screen-login');
    }
  }, 1200);
});
