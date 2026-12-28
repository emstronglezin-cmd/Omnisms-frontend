# Console d'administration OmniSMS

Interface de pilotage du service, servie par le projet Vercel `omnisms-frontend` sur la
route **`/admin`**. Elle n'est pas versionnée dans un projet séparé : le plan d'origine
prévoyait un projet Vercel distinct, mais l'outil de déploiement disponible ne permet pas
de créer le premier déploiement d'un projet neuf (`projectSettings` refusé par l'API).
L'isolation est donc obtenue autrement (voir « Sécurité »).

```
api/                          fonctions serverless (Node, CommonJS, zéro dépendance)
├── _lib.js                   outils partagés (préfixe « _ » : jamais exposé en route)
├── console-login.js          POST /api/console-login
├── console-logout.js         POST /api/console-logout
├── console-session.js        GET  /api/console-session
└── console-proxy.js          POST /api/console-proxy  → seul chemin vers /api/admin/*
public/admin/                 interface (aucun script inline)
├── index.html  app.js  style.css
public/test/admin_console.test.js   tests des fonctions (node --test)
```

## Sections et routes backend attendues

| Section | Route backend | État |
|---|---|---|
| Vue d'ensemble | `GET /api/admin/stats` + `GET /api/admin/health` | existe |
| Utilisateurs | `GET /api/admin/users`, `GET /api/admin/user/:id`, `POST …/activate`, `…/deactivate` | existe |
| Abonnements | `GET /api/admin/subscriptions` | existe |
| Paiements | `GET /api/admin/payments` | existe |
| Crédits | `GET /api/admin/credits/payments`, `POST …/match`, `…/reject`, `…/reconcile-expired` | existe |
| Maintenance | `GET` / `PUT /api/admin/maintenance` | **à créer** |
| Annonces | `GET`,`POST /api/admin/announcements` | **à créer** |

Le backend attend l'en-tête **`x-admin-key`** (variable `ADMIN_KEY` côté Render),
et non `Authorization: Bearer`. Le relais envoie les deux, la clé restant côté serveur.

Contrat complet : `docs/PROMPT_BACKEND_ADMIN_MAINTENANCE.md`.

## Sécurité mise en place

| Mesure | Détail |
|---|---|
| Mot de passe | haché **scrypt** dans `ADMIN_PASSWORD_HASH`, comparaison en temps constant |
| Anti-force brute | 5 tentatives / 15 min / IP, puis blocage 15 min |
| Session | cookie `HttpOnly; Secure; SameSite=Strict`, signé HMAC-SHA256, 4 h |
| Clé de console | aléatoire, remise une fois à la connexion, gardée en `sessionStorage`, exigée par le relais en plus du cookie : un script injecté ailleurs sur le domaine ne la connaît pas |
| Anti-CSRF | `SameSite=Strict` + en-tête `X-Admin-Request: 1` + contrôle d'origine |
| SSRF | liste blanche stricte : seuls `/api/admin/…` sont relayés |
| Secret backend | `BACKEND_ADMIN_TOKEN` ajouté côté serveur, jamais exposé au navigateur |
| En-têtes | CSP `default-src 'none'`, `frame-ancestors 'none'`, HSTS, `noindex`, `no-referrer` |
| Journalisation | chaque mutation du backend doit écrire une ligne d'audit (voir le prompt backend) |

Conséquence de la clé de console : **recharger la page oblige à ressaisir le mot de passe.**

## Variables d'environnement (Vercel → projet `omnisms-frontend`)

| Nom | Contenu |
|---|---|
| `ADMIN_PASSWORD_HASH` | sortie de `node tool/admin_password.js` (*Sensitive*) |
| `ADMIN_SESSION_SECRET` | `openssl rand -hex 32` (*Sensitive*) |
| `BACKEND_BASE_URL` | `https://omnisms-backend.onrender.com` |
| `BACKEND_ADMIN_TOKEN` | même valeur que **`ADMIN_KEY` côté Render** (*Sensitive*) |

Après modification : **redéployer** (les fonctions lisent leur environnement au déploiement).

Changer le mot de passe :
```bash
node tool/admin_password.js            # affiche le nouveau hachage
# Vercel → omnisms-frontend → Settings → Environment Variables → ADMIN_PASSWORD_HASH
# puis Deployments → Redeploy
```

## Mise en service

1. Sur **Render**, la variable `ADMIN_KEY` doit valoir exactement le jeton
   `BACKEND_ADMIN_TOKEN` du projet Vercel (le jeton est remis avec la livraison).
2. Ouvrir `https://omnisms-frontend-drab.vercel.app/admin`, se connecter.
3. Si le badge affiche « Backend : configuré » et que les statistiques
   s'affichent, la chaîne complète fonctionne.

## Tests

```bash
node --test public/test/admin_console.test.js
```

Couvrent : mot de passe, session signée et expirée, clé de console, anti-CSRF, origine,
liste blanche des chemins, refus sans session, backend non configuré.

## Limites connues

- Limitation de débit en mémoire : remise à zéro au redémarrage d'une instance. Pour une
  garantie forte, ajouter un pare-feu Vercel ou un compteur partagé (Redis).
- La console partage le domaine du site public. La clé de console compense, mais un projet
  Vercel séparé resterait préférable si l'API le permet un jour.
