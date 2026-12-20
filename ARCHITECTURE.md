# Architecture Karanta V3

React et TanStack Router. Le point d’entrée est src/routes/v3.tsx. Les routes sous src/routes/v3/ composent les écrans de src/features/v3/. Laisser le générateur gérer src/routeTree.gen.ts.

- Catalogue et lecture en QA via /v3/apprendre, /v3/cours/$bookId et /v3/lecture/$sessionId. Distinguer /v3/seance, démonstration guidée.
- Discipline → Livre ou méthode → Chapitre → Leçon → Séance → Ressource. Suivre la progression par séance, de not_started à in_progress puis completed et validated. La fin de lecture ne vaut pas validation.
- Distinguer compte Auth et profil apprenant. Contrôler le lien parental, les affectations du personnel et les droits de diffusion côté serveur.
- Réutiliser platform/client.ts, les services learning et profile-identity. En QA, les fonctions qa_study_v3, qa_team_v3 et qa_classes_v3 couvrent étude, édition et classes.
- Classes.tsx et Voice.tsx gèrent planning, appel et échanges audio. Vérifier le lien course_cohorts avant validation pédagogique. Séparer devoir corrigé et séance validée.
- Les espaces privés homework et course-media sont distincts. Limites QA de 25 et 500 Mo respectivement. Ne pas mettre les médias privés dans le cache public.
- public/v3/sw.js fournit une page de secours et des ressources publiques. Le téléchargement de cours hors ligne reste à spécifier.

## L2.4.2

Le cours d’une classe est choisi parmi les cours publiés et déjà attribués à l’enseignant. Le service vérifie le rattachement et les droits en base. Les liens de réunion V3 sont stockés dans private.qa24_lessons.room_url et délivrés sur demande par qa_classes_v3('join'), dans le créneau autorisé. L’accès direct externe des mineurs et des âges inconnus reste fermé jusqu’à une intégration fournisseur permettant les contrôles requis.
