# Intégration organisations — travail préparatoire

Référence : `Omnisms-backend/docs/openapi-orgs.yaml`, révision backend
`b357769`. Ce fichier est un **contrat cible**, et non une indication de mise
à disposition : consulter `docs/org-readiness.md` dans le backend avant toute
activation. Les routes étaient absentes du serveur configuré lors du contrôle.

Les classes de `lib/models/organizations/org_api_models.dart` sont générées
pour les réponses déclarées dans le contrat. Pour les régénérer, installer
PyYAML et utiliser Flutter/Dart 3.47.7, puis :

```sh
python3 tool/generate_org_models.py ../Omnisms-backend/docs/openapi-orgs.yaml
```

Le générateur ne produit volontairement pas de classes de requêtes PATCH : un
champ absent et un champ explicitement `null` ont des sens différents. Les
valeurs `enum` restent des chaînes issues du serveur ; elles ne servent pas à
accorder des permissions côté client.

`OrgApiService` est une première implémentation **en lecture seule**, non
branchée à l'application : lectures paginées et détails des organisations,
contacts, listes, modèles, imports, campagnes, destinataires, crédits et
statistiques. Elle
utilise `AuthService`, `ApiConfig` et un délai de 35 s ; seules les lectures
sont relancées après une erreur temporaire. Une réponse 404, 403 ou invalide
n'est jamais transformée en données vides. Il n'existe pas d'`ApiService`
commun dans le dépôt actuel.

Il reste notamment à concevoir et tester les autres opérations, les providers,
l'interface, l'onboarding, la gestion des rôles et les tests associés. Le
contrat ne décrit pas de rôle courant dans la réponse Organization, de liste
des membres, de catalogue de packs, ni de champ de taille dans OrganizationCreate.
Il ne faut pas les déduire. L'envoi, la planification, la facturation et le
checkout requièrent aussi l'achèvement des sécurités backend documentées ; ils
ne doivent pas être activés sur la seule base du contrat. Pas de version 3.1 ni
de publication tant que le repositionnement n'est pas terminé et validé.
