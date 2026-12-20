# Karanta V3 · L2.5 Majliss · 20 décembre 2026

**Décision** — lot de transmission orale en QA. Aucune modification de la production. [L2.4.2](https://github.com/Kayrodigital/diakspora-karanta-online/blob/feat/karanta-v3-l242/PROJECT_STATUS.md) · [Inventaire Figma initial](qa/L241_ECRANS.md) · [Feuille de route](ROADMAP.md).

## Fonctionnalités

- Catalogue connecté aux tables Majliss existantes (village → professeur → enregistrement). Direction graphique Figma, illustration Higgsfield I05, navigation par liens partageables, états préparation/retrait/connexion.
- Touba (Guinée) et Oustaz Banfa Djondoya publiés en QA avec autorisation explicite. Quatre enregistrements gratuits et approuvés déjà présents. Les fichiers d’origine OGG/Opus sont conservés sans réencodage. Une collection fictive séparée contient deux signaux synthétiques de 8 et 9 secondes pour la recette.
- Élément audio unique dans Shell V3. Mini-lecteur persistant entre routes, pause, recherche de position, piste suivante/précédente et lecture continue dans la même collection. Media Session API sur navigateurs compatibles.
- Reprise, historique et favoris par profil. Réutilisation de profile_media_progress et nouvelle table profile_media_favorites avec RLS. Le visiteur conserve uniquement ses identifiants de pistes, positions et favoris locaux, qu’il peut effacer. Les données connectées restent en base et en mémoire.
- Faible connexion : métadonnées uniquement au catalogue, demande du média à l’action d’écoute, point sauvegardé toutes les 15 secondes, à la pause et au changement de piste, reprise de synchronisation si le réseau revient. URL signée de 15 minutes. Aucune mise en cache des audios, API, profils ou URL signées. PWA : page de secours et illustration publique statique uniquement.
- Publication gratuite, dates, validation, village et professeur publiés et association contrôlés côté serveur pour catalogue et storage. Les droits de dépôt/gestion historiques restent réservés aux rôles habilités.

## Recette ciblée

- PASS — présence et taille de quatre objets réels, téléchargement signé autorisé en QA, décodage Opus avec ffprobe.
- PASS — qa/l25_check.sql (transaction annulée) : gratuit, brouillon, Premium, retrait, favoris par profil, reprise partagée parent/élève et refus autre profil.
- PASS — navigateur Chromium local branché sur la QA : lecture effective d’un Opus de Touba, maintien du lecteur entre les routes, reprise après rechargement, enchaînement automatique, favoris, largeurs 320/390/768/1440 sans débordement horizontal.
- PASS — TypeScript ciblé et qa/l25_cache_check.cjs (cache limité aux ressources statiques).
- Migrations et publication QA : qa/l25_majliss.sql et qa/l25_touba.sql. Aucun téléchargement audio durable.

## Limites / prochaine étape

Les titres WhatsApp d’origine et la mention de normalisation sont conservés. Une vérification appareil réel iOS/Android est nécessaire pour Opus, lecture écran verrouillé et Media Session. Les interruptions brutales, la concurrence multi-appareils et l’intégration graphique complète ne sont pas certifiées. Le lecteur ne prend en charge que les audios gratuits vérifiés de storage ou les deux sons QA ; aucune diffusion Premium et aucun téléchargement hors connexion réel. Les URL déjà signées expirent dans les 15 minutes ; un retrait empêche toute nouvelle signature. Une revue renforcée sera nécessaire avant tout cache durable de fichiers autorisés et intégration du futur catalogue Premium.

Prochain lot proposé : L2.6 Exercices, autocorrection et mémorisation. Conserver les liens avec le parcours canonique.
