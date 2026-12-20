# Karanta V3 · L2.4.1 · 20 décembre 2026

**Décision proposée** — poursuivre la QA, différer le pilote ouvert. Audit ciblé sans changement applicatif ni modification de production.

[Prévisualisation L2.4](https://diakspora-karanta-online-krgkmdq0a-kayro-digital.vercel.app/v3/) protégée par Vercel · [Inventaire Figma](qa/L241_ECRANS.md) · [Suite proposée](ROADMAP.md)

## Version vérifiée

main 0e210052 → L1 f4bfe9a7 → L2 061ddd90 → L2.0 4b4a0452 → L2.1 6262c01d → L2.2 ba743a0a → L2.3 da230d95 → L2.4 f8cfa7d8. Chaque étape ajoute un commit sans retard. Aucun regroupement de branches nécessaire.

- 90 fichiers en écart avec main, aucune suppression. Les 38 imports de routes historiques sont conservés parmi 58. Rejouer les parcours historiques de progression et d’identité avant livraison, car des services communs ont évolué.
- Vercel READY. Réponses HTTP 200 via accès autorisé sur accueil, connexion, apprendre, classe et équipe. Ce contrôle ne teste pas les interactions dans le navigateur.
- Les 148 nœuds Figma existent, dont 119 mobiles, 15 tablettes et 14 bureau. Correspondance estimée par famille de fonctions, avec 37 actions principales présentes, 38 partielles, 23 démonstrations, 35 sans équivalent identifié et 15 à vérifier. Les variantes se répètent. Aucun pourcentage global déduit.
- Comparaison visuelle ciblée de Ma classe et Espace professeur avec les captures locales. En QA le planning structure la vue. Rapprocher la hiérarchie des maquettes en priorisant le prochain cours, le devoir et la file de corrections. Illustrations et conformité complète à contrôler sur Vercel.

## Accès vérifiés en QA

Authentification de quatre comptes de test et contrôle anonyme. Appels de consultation aux deux services, sans création de données pédagogiques.

| Profil | Classes | Équipe |
|---|---|---|
| Visiteur | 401 | 401 |
| Professeur | 200, enseignant | 200, professeur |
| Assistant | 400, refus | 200, assistant |
| Élève | 200, un membre par classe | 400, refus |
| Parent | 200, même profil enfant | 400, refus |

Les trois fonctions étude, classes et équipe ne sont pas exécutables par le rôle anonyme. Le jeu QA ne prouve pas l’isolation entre deux familles. Le refus 400 mérite un contrôle du motif et du message utilisateur. Aucun test de bout en bout des cinq profils sur Vercel dans ce lot.

## Données et limites

- En lecture anonyme QA, Al-Akhdari présente 57 numéros distincts de 1 à 57 et 57 liens. Nahou et Tajwid ont chacun une séance avec un lien, diffusion gratuite autorisée en QA seulement. Lecture vidéo intégrale non vérifiée.
- Un livre fictif et sa séance sans lien sont visibles en lecture anonyme QA. Isoler ces données de la recette éditoriale. Aucun quiz en base ni droit Premium actif pour tester une autorisation positive.
- Deux classes, dont un atelier audio de test avec devoir et correction synthétiques. Les essais de micro simulé du lot précédent ne remplacent pas un test sur téléphone réel.

## Priorités avant pilote

1. **Rattacher la classe au cours.** Trois associations pour la classe pilote et zéro pour l’atelier. La règle can_validate_profile_session dépend de course_cohorts pour un enseignant sans droit global. Tester un élève uniquement inscrit dans la nouvelle classe et un enseignant affecté, puis vérifier le refus hors classe.
2. **Contrôler le direct côté serveur.** Le lien peut être renvoyé avant la fenêtre de 15 minutes affichée par l’interface. Vérifier la restriction réelle du fournisseur, la caméra désactivée pour les mineurs et les refus hors créneau.
3. **Rejouer les parcours sur la prévisualisation.** Deux familles distinctes, assistant sans publication, professeur autorisé, accès gratuit et Premium, perte réseau pendant le dépôt, nouvel essai et validation. Vérifier les routes historiques et la reprise de séance.

Un modèle plus puissant est justifié pour la revue croisée des règles d’accès et des droits des mineurs.
