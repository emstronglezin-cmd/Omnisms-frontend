# Console d'administration OmniSMS

Page d'administration déployée **séparément** du site public, sur son propre projet
Vercel (`omnisms-admin`). Cette séparation est volontaire : une faille sur le site
public ou dans la PWA ne donne aucun accès à la console.

```
admin/
├── api/                fonctions serverless (Node, CommonJS, aucune dépendance)
│   ├── _lib.js         outils partagés (préfixe « _ » : non exposé comme route)
│   ├── login.js        POST /api/login   — mot de passe scrypt → cookie signé
│   ├── logout.js       POST /api/logout
│   ├── session.js      GET  /api/session
│   └── proxy.js        POST /api/proxy   — seul chemin vers /api/admin/* du backend
├── public/
│   ├── index.html      interface (aucun script inline : CSP stricte)
│   ├── app.js
│   └── style.css
└── vercel.json         en-têtes de sécurité + sortie statique
```

## Ce que fait la console

| Section | Route backend attendue |
|---|---|
| Vue d'ensemble | `GET /api/admin/overview` |
| Maintenance | `GET`/`PUT /api/admin/maintenance` |
| Annonces | `GET`/`POST /api/admin/announcements`, `PATCH`/`DELETE …/:id` |
| Utilisateurs | `GET /api/admin/users`, `PATCH`/`DELETE …/:id` |
| Organisations | `GET /api/admin/organizations`, `PATCH …/:id` |
| Abonnements | `GET /api/admin/subscriptions`, `POST …/:id/extend`, `…/revoke` |
| Journal | `GET /api/admin/audit` |

Le contrat complet se trouve dans `docs/PROMPT_BACKEND_ADMIN_MAINTENANCE.md`.

## Sécurité mise en place

- Mot de passe unique, vérifié contre un hachage **scrypt** (variable
  `ADMIN_PASSWORD_HASH`), comparaison en temps constant.
- 5 tentatives par quart d'heure et par IP, puis blocage d'un quart d'heure.
- Session : cookie `HttpOnly`, `Secure`, `SameSite=Strict`, signé HMAC-SHA256,
  valable 4 heures. Aucun jeton dans `localStorage`.
- `POST /api/proxy` exige la session, la même origine et l'en-tête
  `X-Admin-Request: 1` (barrière anti-CSRF).
- Liste blanche stricte des chemins relayés : uniquement `/api/admin/…`, donc pas de
  SSRF possible vers un autre hôte.
- Le jeton du backend (`BACKEND_ADMIN_TOKEN`) reste côté serveur, jamais dans le
  navigateur.
- CSP `default-src 'none'`, `frame-ancestors 'none'`, HSTS, `noindex`.

## Variables d'environnement (Vercel → projet `omnisms-admin`)

| Nom | Contenu |
|---|---|
| `ADMIN_PASSWORD_HASH` | sortie de `node tool/admin_password.js` (type *Sensitive*) |
| `ADMIN_SESSION_SECRET` | 32 octets aléatoires, `openssl rand -hex 32` (*Sensitive*) |
| `BACKEND_BASE_URL` | `https://omnisms-backend.onrender.com` |
| `BACKEND_ADMIN_TOKEN` | même valeur que `ADMIN_API_TOKEN` côté backend (*Sensitive*) |

Après avoir changé une variable, **redéployez** le projet : les fonctions lisent leur
environnement au démarrage du déploiement.

## Limites connues

- La limitation de débit est en mémoire : elle se réinitialise à chaque démarrage
  d'instance. Pour une garantie forte, ajoutez un pare-feu Vercel ou un compteur
  partagé (Redis).
- Le blocage par adresse IP est un blocage applicatif, pas un filtrage réseau.
