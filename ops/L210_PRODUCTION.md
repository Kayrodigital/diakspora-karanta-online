# Karanta V3 · Stabilisation et préparation de la production

## Situation vérifiée le 20 décembre 2026

- Production : karanta.diakspora.com, dépôt Kayrodigital/diakspora-karanta-online, branche main au commit 0e2100526b08f21e3750cc167b4e7ad5e5979f9f ; Supabase Karanta (tcbxscwgorxixlwyiico), organisation Diakspora.
- Production : 3 comptes, 3 memberships (owner, teacher, learner), 1 progression, 1 note ; 57 vidéos Al-Akhdari autorisées. Les deux autres livres vidéo sont absents. Préserver aussi la lecture de l’arabe déjà publiée, l'historique et les comptes.
- QA : Supabase Karanta QA (wtwrxxuqdvtfkkeimird), organisation distincte, 67 vidéos et 11 RPC V3, 21 tables privées QA. Les identifiants de profil, d'organisation, d'affectation, de classe et de séance sont spécifiques à chaque environnement.
- Les buckets course-media, homework et majliss-ingestion sont privés dans les deux environnements.
- Le code V3 actuel utilise explicitement le backend QA. La promotion directe vers le domaine de production exposerait l’environnement fictif et ne préserverait pas les comptes réels. Le contrôle de domaine et d'environnement ajouté à L2.10 empêche ce chemin. Le site historique continue de fonctionner.

## Trajectoire de mise en production

1. Confirmer une sauvegarde/restauration de la production (schéma, données et inventaire Storage), le déploiement Vercel précédent et le plan de retour arrière. Ne pas recopier des comptes Auth, mots de passe, données élèves ou médias privés dans QA.
2. Préparer une base de répétition isolée avec le schéma historique de production et des données exclusivement fictives. Les migrations QA sont une référence de comportement ; elles comportent des gardes et identifiants de recette. Ne pas les appliquer en bloc à la production.
3. Porter les RPC et tables privées V3 en migrations ordonnées, avec le périmètre de l'organisation de production résolu explicitement. Retirer la dépendance au groupe fictif et conserver les affectations réelles : ressources et étude (L2.1/L2.2), équipe (L2.3), classes et replays (L2.4), Majliss (L2.5), exercices (L2.6), notifications (L2.7), administration (L2.8), invitations et retours (L2.8.2/L2.9). Ne pas installer les graines de classes, utilisateurs, quiz non validés ou médias fictifs. Reviewer spécialisé sécurité/RLS recommandé.
4. Importer seulement les deux livres vidéo réels et leurs dix ressources autorisées, après résolution des disciplines et affectations de production. Al-Akhdari : conserver les 57 séances et leurs identifiants. Préserver également les livres historiques existants. Les sept thèmes détaillés sans description restent numérotés.
5. Introduire une configuration V3 production séparée (URL et clé publique du projet de production, ID de l'organisation réelle, clé de session distincte) et un backend prêt. Aucun secret serveur dans les variables VITE_. Adapter les routes et le catalogue à des identifiants issus de la base réelle. Vérifier la connexion, la confirmation, le retour QA/production, la récupération sans détournement et les comptes existants.
6. Tests de répétition : mêmes refus d'accès croisés, confidentialité des enfants, droits Premium maintenus, replays et stockage privés, notes, progression, validation, classes, administration, exercices, rappels, invitations et feedback. Relancer le preflight SQL sur la production en lecture seule et comparer les comptes, notes, progressions et le catalogue. Le chiffre de 67 vidéos est un minimum pour les trois livres, et ne doit pas entraîner la suppression d'autres contenus.
7. Si la répétition passe et la sauvegarde est vérifiée, appliquer les migrations production non destructives, vérifier les droits et contenus, tester le candidat Vercel avec l'environnement de production sans le promouvoir. Basculer le domaine uniquement après contrôle. Retour arrière applicatif sur le déploiement précédent ; migrations additives conservées lorsque compatibles, aucune restauration globale sans analyse des écritures intervenues.

## Critères de décision

- Le preflight SQL associé est une vérification minimale en lecture seule. La présence d'un RPC ne prouve pas sa sécurité. La recette RLS et la restauration vérifiée restent indispensables.
- Paiements et vente différés conformément au choix de la bêta.
- V3 reste QA jusqu'à la migration de ses services. La seule présence d'une prévisualisation READY n'est pas un feu vert de production.
