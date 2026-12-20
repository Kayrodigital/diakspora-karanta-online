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

## L2.5 Majliss

Les tables Majliss historiques portent le catalogue et profile_media_progress garde la clé profil + enregistrement. profile_media_favorites suit le même périmètre RLS. Le dernier acteur de la progression est le compte autorisé qui vient de l’écrire (élève ou parent). Les données publiques utilisent catalogClient et les données de profil authClient, tous deux QA. Le lecteur est monté une seule fois dans Shell V3. Les objets storage sont signés à la demande après validation du catalogue, pour 900 secondes. Aucun média privé ou signé dans le service worker. Les deux fichiers MP3 de recette sont de simples signaux synthétiques distincts de Touba.

## L2.6 Exercices et mémorisation

Réutilisation du modèle historique quizzes / quiz_questions / quiz_options / quiz_option_keys / quiz_attempts / quiz_answers et du bridge vers activities par séance. Les tables privées qa26_* ajoutent un registre QA, des métadonnées pédagogiques, les échéances par profil et notion et des jetons d'idempotence. qa26_catalog et qa26_submit servent les seuls quiz gratuits publiés rattachés aux séances et ressources gratuites autorisées ; la correction est calculée côté serveur. Le RPC historique submit_quiz_attempt conserve son comportement pour les quiz hors registre ; les quiz QA ne déclenchent pas de progression de séance ou leçon. qa26_review_list et qa26_review_answer exigent un profil actif et accessible à l'élève ou au parent authentifié. Aucune clé de correction dans le catalogue et aucune tentative du visiteur stockée. Les lectures restent soumises aux politiques existantes et les mutations directes des tentatives enregistrées sont bloquées. Aucun résultat de profil ou corrigé dans les caches PWA.

## L2.7 Notifications

Le flux QA est dérivé à la demande dans private.qa27_events des échéances qa26_review_state, classes attribuées, live_sessions, qa24_voice, présences et profile_session_progress. Aucun snapshot de contenu sensible ni lien audio/visio n'est stocké dans les notifications. private.qa27_preferences et private.qa27_reads portent uniquement les paramètres et clés de lecture par organisation + auth.uid(), avec RLS sans accès direct. Le wrapper public qa27_center est SECURITY INVOKER ; private.qa27_rpc contrôle l'acteur, ses rôles et les relations/affectations actives à chaque lecture ou mutation. Les clés stables changent si la prochaine révision ou le créneau évolue ; une clé inaccessible ne peut pas être marquée lue. Le service worker traite seulement un futur payload générique versionné, sans abonnement ni envoi configuré ; sa navigation reste sur le même domaine et le cache public ne change pas.

## L2.8 Administration

La route /v3/equipe choisit le tableau selon les droits QA. Le RPC public qa28_admin SECURITY INVOKER appelle une fonction privée contrôlant auth.uid(), l’organisation pilote, le profil actif, les rôles et les affectations. Les tables privées qa28_queue et qa28_log sont protégées par RLS sans droits clients directs. Les propositions ciblent les livres qa23_books et sont appliquées sous verrou avec contrôle de révision, du contenu initial et du professeur affecté. Les changements sur les séances et chapitres synchronisent les items de l’éditeur. Les affectations et inscriptions utilisent les tables existantes. Les autorisations sont limitées dans le temps via qa_resource_grants. Script consolidé QA dans qa/l28_admin.sql, déjà appliqué en QA avec correctifs de fonction. Ne pas rejouer sur une base déjà migrée.
