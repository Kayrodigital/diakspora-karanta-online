# L2.10.2 — consolidation et portage progressif (20/12/2026)

**NO-GO production et suppression.** L'utilisateur autorise la consolidation et une bascule après validation ; aucun changement de production n'a été appliqué. Plan Supabase Free inchangé. Conserver Karanta (production) et Karanta QA jusqu'à consolidation ; ne pas toucher à Sabougnouma ; karanta-nouveau est inactif et doit être inspecté/exporté avant suppression.

## Sauvegarde : blocage confirmé
Le tableau de bord Karanta affiche « Free Plan does not include project backups ». Le connecteur ne fournit pas de sauvegarde restaurable et les variables Vercel ne contiennent pas de connexion PostgreSQL. L'environnement de travail ne dispose pas de Supabase CLI/Docker/psql ni d'un mot de passe de base. Le script `backup_local.sh` prépare l'export manuel via CLI (rôles, schéma, données et empreintes), à exécuter sur un poste de confiance et disque chiffré. Il contrôle la destination, lit l'URI sans affichage et n'enregistre aucun secret ; ne pas communiquer le mot de passe dans le chat ni versionner les exports. Syntaxe Bash contrôlée, export non exécuté. Faire l'export pendant une période sans écritures ou utiliser une sauvegarde cohérente vérifiée.

Documentation officielle : https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore et https://supabase.com/docs/guides/self-hosting/restore-from-platform. Restaurer dans une instance Supabase locale isolée, de version PG17 compatible, jamais dans le projet réel. Vérifier les comptes, memberships, données historiques, RLS, triggers, fonctions et ressources ; garder les exports privés. Exporter/inventorier séparément Storage, Auth/SMTP, domaines, secrets et Edge Functions (aucun secret dans GitHub). Production : 0 objet Storage lors de l'audit précédent, à recontrôler au moment de la sauvegarde. Répéter la migration sur un schéma restauré et des données fictives ou anonymisées. Ne pas placer les données réelles dans Karanta QA. Les exports seuls ne constituent pas une preuve de restauration.

## Candidats réalisés
Trois des onze RPC requis :
- `study_candidate.sql` : reprise de séance vidéo gratuite, position, questions/réponses avec rattachement réel cours-classe, pas de staff/pilot QA. Table privée neuve, RLS et wrapper SECURITY INVOKER, validations de position et de message, refus ressources non autorisées. Les 57 vidéos historiques satisfont le filtre de lecture (requête production en lecture seule). Notes et progression restent canoniques.
- `feedback_candidate.sql` : retours bêta et historique limité à l'organisation ; quota de cinq par jour ; liste/état réservés aux administrateurs et propriétaires. Les statistiques portent sur les invitations réelles de l'organisation plutôt que les invitations du pilote QA.
- `invitation_candidate.sql` : marqueur des invitations V3 réel et journal privé séparé à raccorder ensuite au journal admin, vérification adresse confirmée, rôle élève et profil actif, limitation admin/owner, verrou transactionnel. Aucun utilisateur, invitation ou mail précréé. La déclaration de majorité n'est pas une vérification d'âge ; les restrictions mineurs des classes/replays restent obligatoires.

Tous gardent l'interface RPC compatible mais utilisent des objets privés kv3 sans référence au projet fictif. Le candidat d'étude limite volontairement la lecture à la bêta gratuite ; les droits Premium complets nécessitent leur portage. Aucune source religieuse nouvelle n'est publiée. Les gardes du front restent actifs ; aucune bascule de configuration.

## Recettes réalisées, sur QA seulement, rollback
- `python ops/l2102/rehearse.py l292` : PASS (67 vidéos, position, progression, note privée).
- `python ops/l2102/rehearse.py l242` : PASS (rattachement, validation inter-classe, deux familles, créneau, âge/statut).
- `python ops/l2102/rehearse.py study` : PASS (anonyme, accès direct table, professeur sans droit, non-membre, position négative, ressource non autorisée).
- `python ops/l2102/rehearse.py feedback` : PASS (admin, refus, quota).
- `python ops/l2102/rehearse.py invitation` : PASS (invitation et replay, tests combinés avec étude ; replay utilise encore l'ancien service QA).
- Vérifié après rollback : absence des tables kv3 et journal d'invitation ; 8 comptes QA inchangés. Production : baseline NO-GO, 11 RPC manquantes, 3 comptes, 1 note, 1 progression, 57 vidéos. Aucune donnée ni code production modifiés. Contrôle du garde de déploiement PASS.

## Suite impérative
8 RPC à adapter en production : équipe, classes, administration, notifications, quatre exercices/révisions. Faire migrer les tables privées et permissions associées selon les affectations réelles, pas les fixtures. Inclure Majliss, Storage, replays, droits Premium et vérifier la politique historique de création de notes (corrélation organisation-leçon à corriger et tester avant GO). Revue de sécurité spécialisée conseillée compte tenu de l'accès aux profils mineurs. Recette sur base restaurée et validation sécurité AVANT exécution production, puis import/publication des dix vidéos autorisées, configuration réelle et contrôle du front/Vercel. Supprimer QA seulement après recette et confirmation de sauvegarde/retour arrière ; inspecter karanta-nouveau avant suppression définitive. Aucun upgrade.
