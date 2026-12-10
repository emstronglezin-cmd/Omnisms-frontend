# Intégration organisations — état partiel

Référence : `Omnisms-backend/docs/openapi-orgs.yaml`, révision backend
`07648b9` (le contrat est inchangé par rapport à `b357769`). Le 10 décembre
2026, `/api/orgs` demandait une authentification et `/api/status` annonçait
l'API montée ainsi que le worker et l'envoi activés. Cela ne constitue pas un
test authentifié, ni une validation de livraison ou de paiement : consulter
`docs/org-readiness.md` du backend pour les limites et validations restantes.

Les modèles de réponse `lib/models/organizations/org_api_models.dart` sont
générés depuis le contrat. Avec PyYAML et Flutter/Dart 3.47.7 :

```sh
python3 tool/generate_org_models.py ../Omnisms-backend/docs/openapi-orgs.yaml
```

Les champs PATCH absents et explicitement `null` ont des sens différents ;
aucune classe de requête PATCH n'est encore générée. Les chaînes `enum` ne
servent pas à accorder des permissions côté client.

`OrgApiService` propose les lectures du contrat et la création d'organisation.
Il utilise `AuthService`, `ApiConfig` et un délai de 35 s. Les lectures seules
sont relancées en cas d'échec temporaire. La création n'est jamais relancée
automatiquement ; après une réponse incertaine, l'utilisateur doit actualiser
et vérifier toutes les pages avant de pouvoir confirmer une nouvelle tentative.
Les erreurs ne sont pas transformées en données vides. Il n'existe pas
actuellement de classe `ApiService` commune dans ce dépôt.

L'entrée « Mes organisations » dans Paramètres ouvre une liste paginée et un
formulaire nom/type. Elle ne remplace pas l'espace personnel. Le commutateur
d'espace, le choix initial et les écrans complets de gestion, d'envois, de
crédits et de membres restent à réaliser ; le compteur SMS est préparé mais
non raccordé. La taille de l'organisation n'est pas un champ du contrat et
n'est pas envoyée. Le contrat n'expose pas le rôle courant, une liste des
membres ou un catalogue des packs : ne pas les déduire.

Les scénarios de bout en bout avec un compte réel, la facturation, l'opt-out et
la livraison nécessitent encore une validation en environnement approprié.
Pas de version 3.1 ni de publication tant que le repositionnement n'est pas
terminé et validé.
