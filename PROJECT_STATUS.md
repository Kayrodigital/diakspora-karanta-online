# Karanta V3 · L2.4.2 · 20 décembre 2026

**Décision** — lot de corrections en QA. Aucune modification de la production. [Audit L2.4.1](https://github.com/Kayrodigital/diakspora-karanta-online/blob/feat/karanta-v3-l241/PROJECT_STATUS.md) · [Inventaire Figma](qa/L241_ECRANS.md) · [Feuille de route](ROADMAP.md).

## Corrections

- Création d’une classe avec choix obligatoire du cours publié et attribué au professeur. Rattachement atomique via course_cohorts. Association complémentaire depuis le tableau de classe. L’atelier audio fictif QA est associé au Tajwid pour sa recette de récitation.
- File de validations, questions et réponses étendues aux classes V3 actives et aux cours effectivement attribués. Les autorisations d’édition restent inchangées.
- Liens des directs V3 conservés dans le schéma privé. Le planning familial ne reçoit que leur disponibilité. Demande de rejoindre contrôlée par le serveur (membre actif, classe active, séance en cours ou dans les 15 minutes précédentes). Écriture directe d’un lien dans live_sessions rejetée pour ces classes. Le professeur peut consulter le lien pour gérer sa propre salle.
- Direct externe fermé aux mineurs et aux âges inconnus. La date de naissance lue provient de learner_profiles, modifiable uniquement par l’administration habilitée. Aucune intégration fournisseur ne permet encore de garantir la caméra désactivée et d’empêcher le partage d’un lien déjà délivré.

## Recette ciblée

Les migrations QA sont dans qa/l242_classes.sql et qa/l242_learning.sql. Les scripts qa/l242_check.sql, qa/l242_access_check.sql et qa/l24_check.sql vérifient les opérations en transaction annulée.
- PASS — choix de cours, rattachement, progression completed → validated dans une nouvelle classe, refus hors classe, reprise vidéo, question et retour au parent.
- PASS — isolation de deux foyers synthétiques, refus assistant, refus de rejoindre avant ou après le créneau et après annulation, âge inconnu/mineur, lien non exposé dans la table ou le planning familial.
- PASS — accès gratuit, Premium sans droit/avec droit/révoqué, publication refusée à l’assistant. Ce test n’active aucun abonnement réel.
- PASS — non-régression L2.4 (inscription, présence, absence, replay) et TypeScript ciblé. Test navigateur local d’un dépôt audio avec interruption réseau simulée et confirmation rejouée sans second transfert réussi.

## Limites et suite

Aucune donnée de test transactionnelle conservée. Le contrôle n’équivaut pas à une recette de tous les anciens écrans ni à un test réel des fournisseurs Meet/Zoom/Teams. Les comptes QA existants n’ont pas d’âge renseigné, le direct externe est donc fermé côté famille. Prévoir une intégration fournisseur vérifiable, les tests en conditions réelles sur téléphone et l’accès Premium complet au lecteur avant pilote. La prévisualisation de branche doit être contrôlée séparément.

Prochain lot proposé : L2.5 Majliss, écoute continue et PWA. Conserver la séparation QA/production.
