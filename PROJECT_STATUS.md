# Karanta V3 · Lot L2.6 · 20 décembre 2026

**Décision** — Exercices et mémorisation en QA, branche feat/karanta-v3-l26 à partir du L2.5. Production inchangée. [Bilan L2.5](https://github.com/Kayrodigital/diakspora-karanta-online/blob/feat/karanta-v3-l25/PROJECT_STATUS.md) · [Roadmap](ROADMAP.md).

## Fonctionnalités

- 59 quiz rattachés aux activités des séances canoniques, 121 questions, 25 notions : 57 séances Al-Akhdari, Nahou et Tajwid. Aucun exercice publié pour le livre fictif. Contenus de recette à valider pédagogiquement ; glossaire Al-Akhdari et reprises cumulatives, exemples de Nahou du résumé existant, introduction au Tajwid.
- QCM interactifs, indice facultatif, progression, résultat, explication, source et nouvel essai. Mémorisation cumulative par révélation puis masquage des mots pour les deux phrases de Nahou.
- Correction serveur à partir des clés existantes. Visiteur gratuit : correction éphémère. Profil élève ou parent autorisé : tentatives et erreurs conservées, idempotence d'envoi.
- Révision dans l'espace élève/parent (profil sélectionné). Cartes par notion, échéances, erreurs cumulées, notion consolidée à partir du troisième palier et 12 derniers quiz. Réponse erronée : +10 min ; réponses réussies aux échéances : +1/3/7/14/30 jours. Les réponses trop précoces ne font pas avancer le palier.
- Architecture React/TanStack et design system V3 conservés. Les anciens entraînements L2.2 sont distingués des nouvelles tentatives corrigées côté serveur. Les quiz sont facultatifs : ni achèvement, ni validation automatique de séance.

## Recette ciblée

- PASS — migration QA, 59 quiz accessibles, 121 questions, 25 notions, activités sans soumission/validation obligatoires.
- PASS — qa/l26_check.sql (rollback) : catalogue anonyme, clés masquées, correction 0/100, doublons, tentative falsifiée bloquée, parent autorisé, autre profil refusé, répétition avant/après échéance, progression de séance et ancienne progression inchangées, Premium et brouillon refusés.
- PASS — TypeScript ciblé des nouveaux composants et service. Chromium local connecté aux RPC QA : 0 puis 100 %, indice, mémorisation progressive, correction, aucun débordement à 320/390/768/1440 px, aucune erreur JS. Parcours authentifiés contrôlés par SQL ; recette visuelle authentifiée dans l'application Vercel à réaliser.
- Schéma et seed QA : qa/l26_practice.sql et qa/l26_seed.sql, à appliquer ensemble dans une transaction. Ne pas appliquer en production. Le bridge historique quiz-activité nécessite que activity_id soit temporairement nullable pendant le seed, la contrainte NOT NULL est restaurée avant commit.

## Limites / prochaine étape

Les questionnaires sont une base formative provisoire, pas une certification de maîtrise ni un contrôle religieux. Vérifier les formulations et les sources avec l'Imam Ba ; ne pas assimiler les QCM à une correction de récitation. Pas de notation phonétique, transcription vocale ni exercice de verset inventé. Révision hors ligne et notifications différées, interface de création/édition avancée des quiz à prévoir. Pas de modification des contenus et droits Premium existants en production. Revue renforcée recommandée pour la rédaction religieuse, les permissions et la release.

Prochain lot proposé : L2.7 — notifications et rappels programmés, y compris révisions dues, cours de classe et suivi parental.
