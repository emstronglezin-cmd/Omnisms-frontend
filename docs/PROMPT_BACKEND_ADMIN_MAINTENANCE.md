# Prompt à donner à l'agent backend — maintenance, annonces et compléments d'administration

> Ce document décrit **exactement** ce que le frontend livré attend du backend.
> Il a été rédigé après lecture du code réel du dépôt backend
> (`routes/admin.js`, `routes/credits.admin.js`, `server.js`) : les routes déjà
> présentes y sont rappelées, seules les manquantes sont à créer.

---

## 0. Ce qui existe déjà (à ne pas casser)

Monté dans `server.js` :

| Montage | Fichier | Protection |
|---|---|---|
| `/api/admin` et `/admin` | `routes/admin.js` | `x-admin-key` == `ADMIN_KEY` (temps constant), ou jeton d'un UID de `ADMIN_UIDS` |
| `/api/admin/credits` | `routes/credits.admin.js` | idem + limitation 120 req / 5 min |

Routes existantes :

```
GET  /api/admin/health
GET  /api/admin/stats
GET  /api/admin/users?limit&after&subscribed=true|false
GET  /api/admin/user/:userId
POST /api/admin/user/:userId/activate      body { reason, amount }
POST /api/admin/user/:userId/deactivate
GET  /api/admin/payments?limit&after&status
GET  /api/admin/subscriptions?limit
GET  /api/admin/credits/payments
POST /api/admin/credits/payments/:txnId/match
POST /api/admin/credits/payments/:txnId/reject
POST /api/admin/credits/adjust
POST /api/admin/credits/reconcile-expired
GET  /api/admin/credits/payments/export.csv
GET  /api/admin/credits/ledger/:uid
```

La console d'administration déjà déployée consomme ces routes telles quelles.
**Ne renommez rien, ne changez pas les formes de réponse existantes.**

---

## 1. À créer — état de service public (priorité 1)

Le backend possède déjà `GET /api/status`, qui renvoie l'état technique
(`status`, `version`, `port`, `smsProvider`, `queue`…). Il faut **l'enrichir d'un
objet `maintenance`** — ajout additif, aucun client existant n'est cassé :

```json
{
  "status": "OmniSMS Backend v4.0 running",
  "...": "champs actuels inchangés",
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
  }
}
```

Règles :

- `maintenance.enabled` vaut `true` si le drapeau est actif **ou** si l'heure
  courante est comprise entre `startsAt` et `endsAt` (calcul à la requête, aucune
  tâche planifiée nécessaire).
- `blockedSurfaces` ⊆ `["android","ios","web"]`. Liste vide = toutes les
  plateformes.
- `announcement` = annonce active la plus récente, ou l'objet vide ci-dessus.
- Cette partie de la route est **publique** : elle ne doit contenir aucun
  compteur d'utilisateurs, aucune erreur interne, aucun secret.
- Ne mettez jamais la maintenance dans un middleware qui bloquerait aussi
  `/api/status` lui-même : les clients doivent pouvoir lire l'état pendant la
  maintenance.

**Déjà consommatrice :** application Flutter (`lib/services/service_status_service.dart`),
PWA (`public/maintenance.js`). Les deux **échouent ouvert** : sans ce champ, elles
s'ouvrent normalement. Rien ne casse tant que ce n'est pas livré, et rien n'est à
redéployer côté frontend le jour où ça l'est.

---

## 2. À créer — pilotage de la maintenance (priorité 2)

```
GET /api/admin/maintenance
→ 200 {"success":true,"data":{"enabled":false,"message":"","startsAt":null,
        "endsAt":null,"blockedSurfaces":[],"updatedAt":"…","updatedBy":"…"}}

PUT /api/admin/maintenance
body {"enabled":true,"message":"Mise à jour en cours","startsAt":null,
      "endsAt":"2026-12-24T12:00:00.000Z","blockedSurfaces":["android","web"]}
→ 200 {"success":true,"data":{…même forme que GET…}}
```

Validation (sinon `422 {"success":false,"code":"VALIDATION"}`) :
`message` ≤ 400 caractères, `endsAt` > `startsAt`, surfaces autorisées uniquement.

Stockage : une seule ligne de configuration, par exemple la collection Firestore
`settings` document `service` (le backend est déjà sur Firestore, aucun nouveau
service à introduire). Écrivez `updatedAt` et `updatedBy`.

Ces deux routes sont celles que la console appelle déjà (`PUT` au moment
d'enregistrer). Tant qu'elles n'existent pas, la console affiche
« cette route n'existe pas encore côté backend » et n'invente aucun succès.

---

## 3. À créer — annonces (priorité 3)

```
GET    /api/admin/announcements?limit=25&page=1
→ {"success":true,"data":{"items":[{"id","title","message","level","active",
   "startsAt","endsAt","createdAt"}],"total":3}}

POST   /api/admin/announcements
body {"title":"…","message":"…","level":"info","active":true,"startsAt":null,"endsAt":null}
→ 201 {"success":true,"data":{"id":"…"}}

PATCH  /api/admin/announcements/:id      champs facultatifs
DELETE /api/admin/announcements/:id
```

`level` ∈ `info | warning | critical`, `title` ≤ 120, `message` ≤ 500 caractères.
L'annonce active apparaît dans `GET /api/status` (section 1).

---

## 4. À créer — journal d'audit (priorité 4)

`routes/admin.js` journalise aujourd'hui via `logAdmin` / `logAdminError`
(console). Exposez ces écritures :

```
GET /api/admin/audit?page=1&limit=50
→ {"success":true,"data":{"items":[{"id","action","target","payload","createdAt"}],"total":310}}
```

Aucune donnée sensible dans `payload` (jamais de clé, jeton, mot de passe).
Ne stockez pas d'adresse IP en clair : si vous en avez besoin, stockez
`sha256(ip + ADMIN_KEY)`.

---

## 5. Administrer les organisations (priorité 5)

Les organisations existent (`routes/orgs.js`, `routes/orgCampaigns.js`…) mais
n'ont aucune vue d'administration. À ajouter :

```
GET   /api/admin/organizations?search=&page=1&limit=25
→ {"success":true,"data":{"items":[{"id","name","createdAt","disabled",
   "memberCount","ownerId"}],"total":18}}

PATCH /api/admin/organizations/:id
body {"action":"disable"} | {"action":"enable"} | {"action":"rename","name":"…"}
```

Une organisation désactivée renvoie `403 {"code":"ORGANIZATION_DISABLED"}` sur ses
propres routes ; les conversations personnelles de ses membres continuent de
fonctionner.

---

## 6. Sécurité exigée sur toutes ces routes

- Même protection que l'existant : `x-admin-key` === `ADMIN_KEY`, comparaison en
  temps constant, limitation de débit (`ADMIN_RATE_LIMIT_*`).
- Chaque mutation écrit une ligne d'audit, y compris les refus 4xx.
- Aucune route d'administration ne doit être accessible sans clé, y compris par
  une méthode HTTP inattendue.
- Ne renvoyez jamais de secret ni de hachage dans une réponse.
- `DELETE` d'un utilisateur, s'il est ajouté un jour, exige
  `{"confirm":"<userId>"}` : sans cela `422`.

---

## 7. Variables d'environnement

| Variable | Rôle |
|---|---|
| `ADMIN_KEY` | **existe déjà**. Doit contenir exactement la valeur du `BACKEND_ADMIN_TOKEN` du projet Vercel (sinon la console reçoit `403 INVALID_ADMIN_KEY`). |
| `ADMIN_RATE_LIMIT_MAX` | facultatif, défaut 120 sur 5 minutes |

Sur Render : `ADMIN_KEY` = le jeton fourni avec la livraison de la console.
Après modification d'une variable, Render redéploie automatiquement.

---

## 8. Tests d'acceptation à livrer

```bash
BASE=https://omnisms-backend.onrender.com
KEY=$ADMIN_KEY

# 1. État public enrichi
curl -s $BASE/api/status | jq '.maintenance.enabled'        # false
curl -s $BASE/api/status | jq '.status'                     # inchangé (régression)

# 2. Clé absente / invalide
curl -s -o /dev/null -w '%{http_code}\n' $BASE/api/admin/maintenance   # 401
curl -s -o /dev/null -w '%{http_code}\n' -H 'x-admin-key: faux' $BASE/api/admin/maintenance  # 403

# 3. Cycle de maintenance
curl -s -H "x-admin-key: $KEY" $BASE/api/admin/maintenance | jq
curl -s -X PUT -H "x-admin-key: $KEY" -H 'Content-Type: application/json' \
  -d '{"enabled":true,"message":"Test","startsAt":null,"endsAt":null,"blockedSurfaces":["web"]}' \
  $BASE/api/admin/maintenance | jq '.success'
curl -s $BASE/api/status | jq '.maintenance.enabled'        # true
curl -s -X PUT -H "x-admin-key: $KEY" -H 'Content-Type: application/json' \
  -d '{"enabled":false,"message":"","startsAt":null,"endsAt":null,"blockedSurfaces":[]}' \
  $BASE/api/admin/maintenance > /dev/null
curl -s $BASE/api/status | jq '.maintenance.enabled'        # false

# 4. Validation
curl -s -o /dev/null -w '%{http_code}\n' -X PUT -H "x-admin-key: $KEY" \
  -H 'Content-Type: application/json' -d '{"enabled":true,"message":"'"$(printf 'x%.0s' {1..500})"'"}' \
  $BASE/api/admin/maintenance                               # 422

# 5. Non-régression des routes existantes
curl -s -H "x-admin-key: $KEY" $BASE/api/admin/stats | jq '.stats.totalUsers'
curl -s -H "x-admin-key: $KEY" $BASE/api/admin/users?limit=5 | jq '.count'

# 6. Le jeton n'apparaît dans aucun journal
grep -ri "$KEY" logs/ || echo 'OK : clé absente des journaux'
```

---

## 9. Ordre de livraison conseillé

1. `maintenance` dans `GET /api/status` → l'écran de maintenance devient
   opérationnel côté clients, sans aucune livraison frontend.
2. `GET`/`PUT /api/admin/maintenance` → la console pilote réellement.
3. `announcements`.
4. `audit`.
5. `organizations`.

Livrez par petits morceaux : la console affiche pour chaque route absente un
message explicite et n'empêche jamais l'usage des sections déjà disponibles.
