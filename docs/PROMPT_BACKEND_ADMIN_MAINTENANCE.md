# Prompt à donner à l'agent backend — état de service, maintenance et API d'administration

> Copiez tout ce document dans la conversation de l'agent qui travaille sur le dépôt
> **backend** OmniSMS. Il décrit le contrat exact attendu par le frontend déjà livré
> (application Flutter et PWA). Ne modifiez pas les noms de routes, de champs ou les
> codes d'erreur : le client est déjà écrit de cette façon.

---

## 0. Objectif

Le frontend possède maintenant :

1. un **écran de maintenance** (application Flutter + PWA) qui s'affiche quand le
   service est arrêté, en lisant un état public ;
2. une **page d'administration** déployée sur Vercel (route `/admin` du projet `omnisms-frontend`) qui pilote la
   maintenance, les annonces, les utilisateurs, les organisations et les abonnements.

La page d'administration n'appelle jamais votre API depuis le navigateur : elle passe
par une fonction serverless Vercel qui ajoute un **jeton d'administration** gardé côté
serveur. Autrement dit, le backend n'a qu'à exposer une API d'administration protégée
par un jeton statique, et une route publique d'état.

**Contraintes absolues :**

- Ne touchez pas à SMSGateway, à ses routes, à sa configuration ni à ses variables
  d'environnement.
- Ne supprimez aucune donnée ni aucune fonctionnalité existante.
- Ne renvoyez jamais un secret (clé, mot de passe, jeton) dans une réponse HTTP.
- Toutes les routes doivent rester derrière HTTPS.
- Aucune route d'administration ne doit être accessible sans le jeton d'administration.

---

## 1. Variables d'environnement à ajouter

| Variable | Rôle | Exemple |
|---|---|---|
| `ADMIN_API_TOKEN` | Jeton statique attendu dans l'en-tête `Authorization: Bearer …` des routes `/api/admin/*`. 32 octets aléatoires minimum (`openssl rand -hex 32`). | `6f1c…` |
| `STATUS_CACHE_SECONDS` | Facultatif, durée de cache de `GET /api/status` (défaut 30). | `30` |

Le jeton est comparé en **temps constant** (`crypto.timingSafeEqual`), jamais avec
`===`, et jamais journalisé.

---

## 2. Modèle de données

### Table `service_settings` (une seule ligne, id = 1)

| Colonne | Type | Défaut | Notes |
|---|---|---|---|
| `maintenance_enabled` | boolean | `false` | |
| `maintenance_message` | text | `''` | 400 caractères max, affiché tel quel |
| `maintenance_starts_at` | timestamptz null | `null` | début planifié |
| `maintenance_ends_at` | timestamptz null | `null` | fin prévue |
| `blocked_surfaces` | jsonb | `[]` | sous-ensemble de `["android","ios","web"]` |
| `updated_at` | timestamptz | `now()` | |
| `updated_by` | text | `'system'` | |

### Table `announcements`

| Colonne | Type | Notes |
|---|---|---|
| `id` | uuid | clé primaire |
| `title` | text | 120 caractères max |
| `message` | text | 500 caractères max |
| `level` | text | `info` \| `warning` \| `critical` |
| `active` | boolean | |
| `starts_at` / `ends_at` | timestamptz null | planification facultative |
| `created_at` | timestamptz | |

### Table `admin_audit_log`

| Colonne | Type | Notes |
|---|---|---|
| `id` | bigserial | |
| `action` | text | ex. `maintenance.update`, `user.suspend` |
| `target` | text null | identifiant visé |
| `payload` | jsonb | **sans donnée sensible** (jamais de mot de passe ni de jeton) |
| `ip_hash` | text | `sha256(ip + ADMIN_API_TOKEN)` — ne stockez pas l'IP en clair |
| `created_at` | timestamptz | |

Toute requête `POST`, `PATCH` ou `DELETE` sur `/api/admin/*` écrit une ligne d'audit,
même quand elle échoue en 4xx (avec `payload.error`).

---

## 3. Route publique d'état — `GET /api/status`

Aucune authentification. Réponse `200` :

```json
{
  "maintenance": {
    "enabled": false,
    "message": "",
    "startsAt": null,
    "endsAt": null,
    "blockedSurfaces": [],
    "updatedAt": "2026-12-23T10:00:00.000Z"
  },
  "announcement": {
    "id": null,
    "title": "",
    "message": "",
    "level": "info",
    "active": false
  },
  "minVersions": { "android": "3.0.0", "ios": "3.0.0", "web": "5.5.0" },
  "updatedAt": "2026-12-23T10:00:00.000Z"
}
```

Règles exactes :

- `maintenance.enabled` vaut `true` si `maintenance_enabled = true` **ou** si l'heure
  courante est dans `[starts_at, ends_at]`. Dans ce dernier cas, calculez la valeur au
  moment de la requête, ne dépendez pas d'une tâche planifiée.
- `announcement` renvoie l'annonce active la plus récente, ou l'objet vide ci-dessus.
- En-têtes de réponse : `Cache-Control: public, max-age=30, stale-while-revalidate=60`.
- **Ne jamais** exposer de compteur d'utilisateurs, d'erreur interne ou de secret.
- La route doit répondre même si la base est indisponible (`503` + corps
  `{"success":false,"code":"STATUS_UNAVAILABLE"}`) : le client traite alors l'erreur
  comme « service normal » (échec ouvert), il ne bloque jamais les utilisateurs.

Le client Flutter (`lib/services/service_status_service.dart`) et la PWA
(`public/maintenance.js`) appellent exactement cette route, avec un délai de 8 s,
et affichent l'écran de maintenance quand `maintenance.enabled` vaut `true`.

---

## 4. API d'administration — préfixe `/api/admin`

### 4.1 Authentification et réponses

- En-tête obligatoire : `Authorization: Bearer $ADMIN_API_TOKEN`.
  Jeton absent ou invalide → `401 {"success":false,"code":"UNAUTHORIZED"}`.
- Corps et réponses en JSON. Format de succès :
  `{"success":true,"data":…}`. Format d'erreur :
  `{"success":false,"code":"…","message":"…"}`.
- Codes : `400` requête invalide, `401` non autorisé, `403` interdit, `404` inconnu,
  `409` conflit, `422` validation, `429` trop de requêtes, `500` interne.
- Limitation de débit : 120 requêtes / minute / IP sur `/api/admin/*`, réponse `429`
  avec `Retry-After`.
- Toutes les mutations sont journalisées dans `admin_audit_log`.

### 4.2 Maintenance

```
GET /api/admin/maintenance
→ {"success":true,"data":{"enabled":false,"message":"","startsAt":null,
   "endsAt":null,"blockedSurfaces":[],"updatedAt":"…","updatedBy":"…"}}

PUT /api/admin/maintenance
body {"enabled":true,"message":"Mise à jour en cours","startsAt":null,
      "endsAt":"2026-12-24T12:00:00.000Z","blockedSurfaces":["android","web"]}
→ {"success":true,"data":{…même forme que GET…}}
```

Validation : `message` ≤ 400 caractères, `endsAt` postérieur à `startsAt`,
`blockedSurfaces` ⊆ `["android","ios","web"]`. Toute valeur hors de ces bornes → `422`.

### 4.3 Annonces

```
GET    /api/admin/announcements?active=true|false&limit=50&page=1
→ {"success":true,"data":{"items":[{"id","title","message","level","active",
   "startsAt","endsAt","createdAt"}],"page":1,"limit":50,"total":3}}

POST   /api/admin/announcements
body {"title":"…","message":"…","level":"info","active":true,
      "startsAt":null,"endsAt":null}
→ 201 {"success":true,"data":{"id":"…"}}

PATCH  /api/admin/announcements/:id      (mêmes champs, tous facultatifs)
DELETE /api/admin/announcements/:id      → {"success":true,"data":{"deleted":true}}
```

`level` ∈ `info` \| `warning` \| `critical`. `title` ≤ 120, `message` ≤ 500 caractères.

### 4.4 Utilisateurs

```
GET   /api/admin/users?search=&page=1&limit=25&status=all|active|suspended
→ {"success":true,"data":{"items":[{"id","name","phone","email","createdAt",
   "suspended","role","lastSeenAt","messageCount","organizationCount",
   "subscription":{"plan":"free|premium","expiresAt":null}}],
   "page":1,"limit":25,"total":120}}

PATCH /api/admin/users/:id
body {"action":"suspend"}     → l'utilisateur ne peut plus se connecter (403 à la connexion)
body {"action":"reactivate"}  → rétablit l'accès
body {"action":"revoke_sessions"} → invalide tous les jetons en cours
→ {"success":true,"data":{"id":"…","suspended":true}}

DELETE /api/admin/users/:id
body {"confirm":"<identifiant de l'utilisateur>"}
→ {"success":true,"data":{"deleted":true}}
```

Règles de sécurité :

- `suspend` doit réellement bloquer la connexion **et** le rafraîchissement de jeton ;
  un jeton déjà émis reste valide jusqu'à expiration, sauf si vous maintenez une
  version de session (colonne `session_version`, incrémentée à chaque
  `revoke_sessions`, vérifiée par le middleware d'authentification).
- `DELETE` exige `confirm` égal à l'identifiant : sans cela `422`.
- Ne renvoyez jamais le mot de passe haché, le sel, ni le jeton d'un utilisateur.
- Ne renvoyez pas non plus le contenu de ses messages : la page d'administration
  n'en a pas besoin.

### 4.5 Organisations

```
GET   /api/admin/organizations?search=&page=1&limit=25
→ {"success":true,"data":{"items":[{"id","name","slug","createdAt","disabled",
   "memberCount","ownerId","ownerName"}],"page":1,"limit":25,"total":18}}

PATCH /api/admin/organizations/:id
body {"action":"disable"} | {"action":"enable"} | {"action":"rename","name":"…"}
→ {"success":true,"data":{"id":"…","disabled":false,"name":"…"}}
```

Une organisation désactivée : ses membres voient `403 ORGANIZATION_DISABLED` sur les
routes de cette organisation, mais leurs conversations personnelles continuent de
fonctionner.

### 4.6 Abonnements

```
GET  /api/admin/subscriptions?status=all|free|premium&expiring=30&search=&page=1&limit=25
→ {"success":true,"data":{"items":[{"userId","userName","phone","plan","status",
   "expiresAt","updatedAt","lastPaymentAt"}],"page":1,"limit":25,"total":42}}

POST /api/admin/subscriptions/:userId/extend
body {"days":30,"reason":"geste commercial"}
→ {"success":true,"data":{"userId":"…","plan":"premium","expiresAt":"…"}}

POST /api/admin/subscriptions/:userId/revoke
body {"reason":"remboursement"}
→ {"success":true,"data":{"userId":"…","plan":"free","expiresAt":null}}
```

`days` entre 1 et 365. `reason` obligatoire (10 caractères minimum) et journalisée.
**Ne modifiez pas** le chemin de paiement existant (LeekPay / SasPay) : ces deux routes
ne font qu'ajuster l'état de l'abonnement, elles n'appellent aucun prestataire.

### 4.7 Journal d'audit

```
GET /api/admin/audit?page=1&limit=50
→ {"success":true,"data":{"items":[{"id","action","target","payload","createdAt"}],
   "page":1,"limit":50,"total":310}}
```

`payload` ne doit contenir aucun secret. `ip_hash`, jamais l'IP en clair.

### 4.8 Diagnostic

```
GET /api/admin/overview
→ {"success":true,"data":{"version":"3.0.0","uptimeSeconds":12345,
   "database":{"ok":true,"latencyMs":4},
   "counts":{"users":120,"organizations":18,"premiumUsers":42,
             "messagesToday":3100},
   "maintenance":{"enabled":false},"announcement":{"active":false}}}
```

Cette route alimente le tableau de bord de la page d'administration. Des compteurs
agrégés sont attendus, aucun contenu de message.

---

## 5. Tests d'acceptation à fournir avec la livraison

```bash
BASE=https://omnisms-backend.onrender.com
TOKEN=$ADMIN_API_TOKEN

# 1. Route publique, sans jeton
curl -s $BASE/api/status | jq '.maintenance.enabled'          # false
curl -sI $BASE/api/status | grep -i cache-control             # public, max-age=30…

# 2. Sans jeton : refus
curl -s -o /dev/null -w '%{http_code}\n' $BASE/api/admin/maintenance   # 401

# 3. Avec jeton : lecture et écriture
curl -s -H "Authorization: Bearer $TOKEN" $BASE/api/admin/maintenance | jq
curl -s -X PUT -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"enabled":true,"message":"Test","startsAt":null,"endsAt":null,"blockedSurfaces":["web"]}' \
  $BASE/api/admin/maintenance | jq '.success'
curl -s $BASE/api/status | jq '.maintenance.enabled'          # true
curl -s -X PUT -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"enabled":false,"message":"","startsAt":null,"endsAt":null,"blockedSurfaces":[]}' \
  $BASE/api/admin/maintenance > /dev/null

# 4. Jeton invalide
curl -s -o /dev/null -w '%{http_code}\n' -H 'Authorization: Bearer faux' $BASE/api/admin/users  # 401

# 5. Le jeton n'apparaît dans aucune réponse journalisée
grep -ri "$TOKEN" logs/ || echo 'OK : jeton absent des journaux'
```

Plus des tests unitaires : validation des bornes (`message` > 400 caractères → 422,
`days` = 0 → 422), et un test qui vérifie que `suspend` renvoie bien 403 à la connexion.

---

## 6. Ce que le frontend fait déjà (ne le cassez pas)

| Client | Appel | Comportement si absent ou en erreur |
|---|---|---|
| Flutter `service_status_service.dart` | `GET /api/status` (délai 8 s) | Aucun blocage : l'application s'ouvre normalement |
| PWA `public/maintenance.js` | `GET /api/status` (délai 8 s) | Aucun blocage |
| Page admin Vercel (`omnisms-admin`) | `POST /api/admin/*` via la fonction `api/console-proxy.js` du projet Vercel | Affiche « API d'administration non disponible » |

Conséquence : tant que vos routes n'existent pas, rien ne casse côté utilisateurs. Dès
que `GET /api/status` répond, l'écran de maintenance devient opérationnel sans nouvelle
livraison du frontend.

---

## 7. Ordre de livraison conseillé

1. Migration SQL + table `service_settings` initialisée à une ligne.
2. `GET /api/status` (sans quoi rien ne s'affiche).
3. Middleware `exigerJetonAdmin` + `GET/PUT /api/admin/maintenance` + audit.
4. `/api/admin/overview` (tableau de bord).
5. `announcements`, puis `users`, `organizations`, `subscriptions`, `audit`.
6. Limitation de débit et incrément de `session_version` à `revoke_sessions`.

Livrez chaque étape déployée : la page d'administration gère l'absence de n'importe
quelle route sans se bloquer, vous pouvez donc livrer par petits morceaux.
